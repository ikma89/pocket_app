import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

class AuthProvider extends ChangeNotifier {
  late Box _box;

  bool _isSetup = false;
  bool _isUnlocked = false;
  bool _isLockEnabled = true; // NEW: Allows disabling the lock from Settings

  String _userName = '';

  int _pinLength = 4;
  int _failedAttempts = 0;
  DateTime? _lockoutUntil;

  String? _pendingShortcut;
  String? get pendingShortcut => _pendingShortcut;
  set pendingShortcut(String? val) {
    _pendingShortcut = val;
    notifyListeners();
  }

  bool get isSetup => _isSetup;
  bool get isUnlocked => _isUnlocked;
  bool get isLockEnabled => _isLockEnabled; // NEW
  String get userName => _userName;

  int get pinLength => _pinLength;
  Duration get lockoutRemaining {
    if (_lockoutUntil == null) return Duration.zero;
    final remaining = _lockoutUntil!.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Future<void> init() async {
    _box = await Hive.openBox('auth_settings');
    _isSetup = _box.get('isSetup', defaultValue: false);
    _isLockEnabled = _box.get('isLockEnabled', defaultValue: true);
    _userName = _box.get('userName', defaultValue: '');

    _pinLength = _box.get('pinLength', defaultValue: 4);
    _failedAttempts = _box.get('failedAttempts', defaultValue: 0);
    final lockoutMs = _box.get('lockoutUntilMs');
    _lockoutUntil = lockoutMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(lockoutMs);

    // If setup is false OR lock is disabled, stay unlocked
    _isUnlocked = !_isSetup || !_isLockEnabled;
    notifyListeners();
  }

  // Salted, iterated hashing (PBKDF2-style). Stored format:
// v2$iterations$saltBase64$hashBase64
  String _hashSecret(String secret) {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    const iterations = 60000;
    final hash = _slowHash(secret, salt, iterations);
    return 'v2\$$iterations\$${base64Encode(salt)}\$${base64Encode(hash)}';
  }

  List<int> _slowHash(String secret, List<int> salt, int iterations) {
    List<int> bytes = utf8.encode(secret);
    for (var i = 0; i < iterations; i++) {
      bytes = sha256.convert([...salt, ...bytes]).bytes;
    }
    return bytes;
  }

  bool _verifySecret(String secret, String? stored) {
    if (stored == null) return false;
    if (!stored.startsWith('v2\$')) {
      // Legacy format: plain SHA-256 hex.
      return stored == sha256.convert(utf8.encode(secret)).toString();
    }
    final parts = stored.split('\$');
    if (parts.length != 4) return false;
    final iterations = int.tryParse(parts[1]);
    if (iterations == null) return false;
    final salt = base64Decode(parts[2]);
    final hash = _slowHash(secret, salt, iterations);
    return base64Encode(hash) == parts[3];
  }

  Future<void> register({
    required String name,
    required String pin,
  }) async {
    await _box.put('isSetup', true);
    await _box.put('isLockEnabled', true);
    await _box.put('userName', name);
    await _box.put('pinHash', _hashSecret(pin));
    // Clean up any security question stored by older versions.
    await _box.delete('securityQuestion');
    await _box.delete('securityAnswerHash');

    _isSetup = true;
    _isLockEnabled = true;
    _isUnlocked = true;
    _userName = name;
    _pinLength = pin.length;
    await _box.put('pinLength', _pinLength);

    notifyListeners();
  }

  bool loginWithPin(String pin) {
    if (lockoutRemaining > Duration.zero) {
      return false;
    }
    final savedHash = _box.get('pinHash') as String?;
    if (_verifySecret(pin, savedHash)) {
      // Migrate legacy hashes to the salted format on successful unlock.
      if (savedHash != null && !savedHash.startsWith('v2\$')) {
        _box.put('pinHash', _hashSecret(pin));
      }
      _failedAttempts = 0;
      _lockoutUntil = null;
      _box.put('failedAttempts', 0);
      _box.delete('lockoutUntilMs');
      _isUnlocked = true;
      notifyListeners();
      return true;
    }
    _failedAttempts++;
    _box.put('failedAttempts', _failedAttempts);
    if (_failedAttempts >= 5) {
      // 30s, then doubling with each further failure, capped at 15 minutes.
      var seconds = 30 << (_failedAttempts - 5);
      if (seconds > 900) seconds = 900;
      _lockoutUntil = DateTime.now().add(Duration(seconds: seconds));
      _box.put('lockoutUntilMs', _lockoutUntil!.millisecondsSinceEpoch);
    }
    notifyListeners();
    return false;
  }

  void unlockWithBiometrics() {
    _failedAttempts = 0;
    _lockoutUntil = null;
    _box.put('failedAttempts', 0);
    _box.delete('lockoutUntilMs');
    _isUnlocked = true;
    notifyListeners();
  }

  void lockApp() {
    if (_isLockEnabled) {
      _isUnlocked = false;
      notifyListeners();
    }
  }

  // NEW: Enable or disable the App Lock requirement
  Future<void> setLockEnabled(bool enabled) async {
    _isLockEnabled = enabled;
    await _box.put('isLockEnabled', enabled);
    if (!enabled) {
      _isUnlocked = true; // Ensure app stays unlocked when disabled
    }
    notifyListeners();
  }

  bool get hasRecoveryCode => _box.containsKey('recoveryCodeHash');

// Generates a new one-time recovery code, stores only its hash,
// and returns the code to show the user exactly once.
  Future<String> generateRecoveryCode() async {
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    final chars =
        List.generate(12, (_) => alphabet[random.nextInt(alphabet.length)]);
    final code =
        '${chars.sublist(0, 4).join()}-${chars.sublist(4, 8).join()}-${chars.sublist(8, 12).join()}';
    await _box.put('recoveryCodeHash', _hashSecret(chars.join()));
    notifyListeners();
    return code;
  }

  bool verifyRecoveryCode(String code) {
    if (lockoutRemaining > Duration.zero) {
      return false;
    }
    final normalized = code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final savedHash = _box.get('recoveryCodeHash') as String?;
    if (_verifySecret(normalized, savedHash)) {
      return true;
    }
    _failedAttempts++;
    _box.put('failedAttempts', _failedAttempts);
    if (_failedAttempts >= 5) {
      var seconds = 30 << (_failedAttempts - 5);
      if (seconds > 900) seconds = 900;
      _lockoutUntil = DateTime.now().add(Duration(seconds: seconds));
      _box.put('lockoutUntilMs', _lockoutUntil!.millisecondsSinceEpoch);
    }
    notifyListeners();
    return false;
  }

  /// Factory reset: remove profile, PIN and recovery code.
  /// App returns to first-time setup.
  Future<void> factoryReset() async {
    await _box.clear();
    _isSetup = false;
    _isUnlocked = false;
    _userName = '';
    _pinLength = 4;
    _failedAttempts = 0;
    _lockoutUntil = null;
    notifyListeners();
  }

  Future<void> resetPin(String newPin) async {
    await _box.put('pinHash', _hashSecret(newPin));
    _pinLength = newPin.length;
    await _box.put('pinLength', _pinLength);
    _failedAttempts = 0;
    _lockoutUntil = null;
    await _box.put('failedAttempts', 0);
    await _box.delete('lockoutUntilMs');
    _isUnlocked = true;
    notifyListeners();
  }
}

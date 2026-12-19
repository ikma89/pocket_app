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

  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    return sha256.convert(bytes).toString();
  }

  Future<void> register({
    required String name,
    required String pin,
  }) async {
    await _box.put('isSetup', true);
    await _box.put('isLockEnabled', true);
    await _box.put('userName', name);
    await _box.put('pinHash', _hashPin(pin));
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
    final savedHash = _box.get('pinHash');
    if (savedHash == _hashPin(pin)) {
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
    await _box.put('recoveryCodeHash', _hashPin(chars.join()));
    notifyListeners();
    return code;
  }

  bool verifyRecoveryCode(String code) {
    if (lockoutRemaining > Duration.zero) {
      return false;
    }
    final normalized = code.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final savedHash = _box.get('recoveryCodeHash');
    if (savedHash != null && savedHash == _hashPin(normalized)) {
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

  Future<void> resetPin(String newPin) async {
    await _box.put('pinHash', _hashPin(newPin));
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

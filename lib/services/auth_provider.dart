import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

class AuthProvider extends ChangeNotifier {
  late Box _box;

  bool _isSetup = false;
  bool _isUnlocked = false;
  bool _isLockEnabled = true; // NEW: Allows disabling the lock from Settings

  String _userName = '';
  String _securityQuestion = '';
  int _pinLength = 4;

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
  String get securityQuestion => _securityQuestion;
  int get pinLength => _pinLength;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    _box = await Hive.openBox('auth_settings');
    _isSetup = _box.get('isSetup', defaultValue: false);
    _isLockEnabled = _box.get('isLockEnabled', defaultValue: true);
    _userName = _box.get('userName', defaultValue: '');
    _securityQuestion = _box.get('securityQuestion', defaultValue: '');
    _pinLength = _box.get('pinLength', defaultValue: 4);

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
    required String question,
    required String answer,
  }) async {
    await _box.put('isSetup', true);
    await _box.put('isLockEnabled', true);
    await _box.put('userName', name);
    await _box.put('pinHash', _hashPin(pin));
    await _box.put('securityQuestion', question);
    await _box.put('securityAnswerHash', _hashPin(answer.toLowerCase().trim()));

    _isSetup = true;
    _isLockEnabled = true;
    _isUnlocked = true;
    _userName = name;
    _securityQuestion = question;
    _pinLength = pin.length;
    await _box.put('pinLength', _pinLength);

    notifyListeners();
  }

  bool loginWithPin(String pin) {
    final savedHash = _box.get('pinHash');
    if (savedHash == _hashPin(pin)) {
      _isUnlocked = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  void unlockWithBiometrics() {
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

  bool verifySecurityAnswer(String answer) {
    final savedHash = _box.get('securityAnswerHash');
    return savedHash == _hashPin(answer.toLowerCase().trim());
  }

  Future<void> resetPin(String newPin) async {
    await _box.put('pinHash', _hashPin(newPin));
    _pinLength = newPin.length;
    await _box.put('pinLength', _pinLength);
    _isUnlocked = true;
    notifyListeners();
  }
}

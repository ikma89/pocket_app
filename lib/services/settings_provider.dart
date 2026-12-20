import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../utils/formatters.dart';

class SettingsProvider extends ChangeNotifier {
  late Box _box;

  ThemeMode _themeMode = ThemeMode.system;
  Color _seedColor = const Color(0xFFC9A227);
  double _textScale = 1.0;
  bool _isHapticsEnabled = true;
  bool _shakeToHide = false;

  ThemeMode get themeMode => _themeMode;
  Color get seedColor => _seedColor;
  double get textScale => _textScale;
  bool get isHapticsEnabled => _isHapticsEnabled;
  bool get shakeToHide => _shakeToHide;

  Future<void> init() async {
    _box = await Hive.openBox('app_settings');
    _loadSettings();
  }

  void _loadSettings() {
    _themeMode = ThemeMode.values[_box.get('themeMode', defaultValue: 0)];
    _seedColor = Color(_box.get('seedColor', defaultValue: 0xFFC9A227));
    _textScale = _box.get('textScale', defaultValue: 1.0);
    _isHapticsEnabled = _box.get('isHapticsEnabled', defaultValue: true);
    _shakeToHide = _box.get('shakeToHide', defaultValue: false);
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    _box.put('themeMode', mode.index);
    notifyListeners();
  }

  void setSeedColor(Color color) {
    _seedColor = color;
    _box.put('seedColor', color.toARGB32());
    notifyListeners();
  }

  void setTextScale(double scale) {
    _textScale = scale;
    _box.put('textScale', scale);
    notifyListeners();
  }

  void setHaptics(bool value) {
    _isHapticsEnabled = value;
    _box.put('isHapticsEnabled', value);
    notifyListeners();
  }

  void setShakeToHide(bool value) {
    _shakeToHide = value;
    _box.put('shakeToHide', value);
    if (!value) amountsHidden = false;
    notifyListeners();
  }

  void toggleAmountsHidden() {
    amountsHidden = !amountsHidden;
    notifyListeners();
  }
}

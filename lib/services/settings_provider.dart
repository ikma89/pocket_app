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
  String _language = 'en';
  String _themePreset = 'dirham'; // dirham | minimal | sand

  ThemeMode get themeMode => _themeMode;
  Color get seedColor => _seedColor;
  double get textScale => _textScale;
  bool get isHapticsEnabled => _isHapticsEnabled;
  String get language => _language;
  bool get isArabic => _language == 'ar';

  void setLanguage(String lang) {
    _language = lang;
    _box.put('language', lang);
    notifyListeners();
  }

  bool get shakeToHide => _shakeToHide;
  String get themePreset => _themePreset;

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
    _language = _box.get('language', defaultValue: 'en');
    _themePreset = _box.get('themePreset', defaultValue: 'dirham');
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

  void setThemePreset(String preset) {
    _themePreset = preset;
    _box.put('themePreset', preset);
    // Accent color follows the preset.
    final seed = switch (preset) {
      'minimal' => const Color(0xFF0F766E), // teal
      'sand' => const Color(0xFFB08968), // sand brown-gold
      _ => const Color(0xFFC9A227), // dirham gold
    };
    _seedColor = seed;
    _box.put('seedColor', seed.toARGB32());
    notifyListeners();
  }
}

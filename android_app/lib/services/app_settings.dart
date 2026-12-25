import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Display preferences that several screens share.
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final instance = AppSettings._();

  static const _themeKey = 'theme_mode';
  static const _textScaleKey = 'text_scale';

  /// Small, normal, large and extra large lesson text.
  static const textScales = [0.85, 1.0, 1.3, 1.7];

  ThemeMode themeMode = ThemeMode.system;
  double textScale = 1.0;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode =
        ThemeMode.values.asNameMap()[prefs.getString(_themeKey)] ??
            ThemeMode.system;
    // Older versions stored the player's font size, where 14 was normal.
    final legacySize = prefs.getDouble('player_font_size');
    final wanted = prefs.getDouble(_textScaleKey) ??
        (legacySize == null ? 1.0 : legacySize / 14);
    textScale = textScales.reduce(
        (a, b) => (a - wanted).abs() <= (b - wanted).abs() ? a : b);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<void> setTextScale(double scale) async {
    textScale = scale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_textScaleKey, scale);
  }
}

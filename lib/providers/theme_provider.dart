import 'package:flutter/material.dart';

import '../core/security/token_storage.dart';

/// Mengelola preferensi tema Terang / Gelap secara persisten melalui TokenStorage.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({required this._tokenStorage});

  final TokenStorage _tokenStorage;
  ThemeMode _themeMode = ThemeMode.light;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  Future<void> loadTheme() async {
    _themeMode = await _tokenStorage.readThemeMode();
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _themeMode = isDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    await _tokenStorage.saveThemeMode(_themeMode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    await _tokenStorage.saveThemeMode(mode);
  }
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../models/user_model.dart';

/// Penyimpanan aman untuk token sesi, JSON pengguna, dan preferensi tema.
/// Menggunakan konstruktor default [FlutterSecureStorage] tanpa parameter deprecated.
class TokenStorage {
  TokenStorage({
    FlutterSecureStorage? storage,
    this._useMemoryOnly = false,
  }) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final bool _useMemoryOnly;

  // Fallback memori apabila dijalankan di lingkungan uji/sandbox tanpa plugin platform.
  final Map<String, String> _memoryFallback = {};

  static const _keyToken = 'sikekar_auth_token';
  static const _keyUser = 'sikekar_user_json';
  static const _keyThemeMode = 'sikekar_theme_mode';

  Future<void> _write(String key, String value) async {
    _memoryFallback[key] = value;
    if (_useMemoryOnly) return;
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      // Tetap aman di memory fallback untuk preview/test.
    }
  }

  Future<String?> _read(String key) async {
    if (_useMemoryOnly) return _memoryFallback[key];
    try {
      final value = await _storage.read(key: key);
      if (value != null) {
        _memoryFallback[key] = value;
        return value;
      }
    } catch (_) {
      // Abaikan dan gunakan memory fallback.
    }
    return _memoryFallback[key];
  }

  Future<void> _delete(String key) async {
    _memoryFallback.remove(key);
    if (_useMemoryOnly) return;
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // Abaikan error platform storage.
    }
  }

  Future<void> saveSession({
    required String token,
    required UserModel user,
  }) async {
    await _write(_keyToken, token);
    await _write(_keyUser, jsonEncode(user.toJson()));
  }

  Future<String?> readToken() => _read(_keyToken);

  Future<UserModel?> readUser() async {
    final raw = await _read(_keyUser);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return UserModel.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> saveUser(UserModel user) async {
    await _write(_keyUser, jsonEncode(user.toJson()));
  }

  Future<void> clearSession() async {
    await _delete(_keyToken);
    await _delete(_keyUser);
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    await _write(_keyThemeMode, mode.name);
  }

  Future<ThemeMode> readThemeMode() async {
    final raw = await _read(_keyThemeMode);
    return switch (raw) {
      'dark' => ThemeMode.dark,
      'light' => ThemeMode.light,
      _ => ThemeMode.light,
    };
  }

  /// Menyamar sebagian token agar aman ditampilkan di layar ringkasan sesi.
  static String maskToken(String? token) {
    if (token == null || token.isEmpty) return 'Tidak ada sesi aktif';
    if (token.length <= 12) return '${token.substring(0, 4)}••••';
    final prefix = token.substring(0, 8);
    final suffix = token.substring(token.length - 4);
    return '$prefix••••••••$suffix';
  }
}

import 'package:supabase_flutter/supabase_flutter.dart' hide AuthException;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../models/user_model.dart';

class AuthResult {
  const AuthResult({
    required this.token,
    required this.user,
  });

  final String token;
  final UserModel user;
}

/// Layanan autentikasi SiKekar terintegrasi Supabase Auth & tabel profiles.
class AuthService {
  SupabaseClient get _client => Supabase.instance.client;
  static String get apiBaseUrl {
    return dotenv.isInitialized
        ? (dotenv.env['SUPABASE_URL'] ?? '')
        : '';
  }

  static const testPesertaEmail = 'peserta@bkkcilacap.go.id';
  static const testPesertaPassword = 'Peserta123!';
  static const testPetugasEmail = 'petugas@bkkcilacap.go.id';
  static const testPetugasPassword = 'Petugas123!';

  Future<AuthResult> login({
    required String email,
    required String password,
    required UserRole selectedRole,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
      throw const AuthException('Format email belum valid.');
    }
    if (password.trim().length < 6) {
      throw const AuthException('Kata sandi minimal 6 karakter.');
    }

    try {
      final response = await _client.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );

      final sbUser = response.user;
      final session = response.session;
      if (sbUser == null || session == null) {
        throw const AuthException('Gagal masuk. Sesi tidak ditemukan.');
      }

      final profile = await _client
          .from('profiles')
          .select()
          .eq('id', sbUser.id)
          .maybeSingle();

      final user = _mapProfileToUserModel(
        sbUser: sbUser,
        profile: profile,
        fallbackRole: selectedRole,
      );

      // Validasi kesesuaian peran dengan switcher di halaman login
      if (user.role != selectedRole) {
        await _client.auth.signOut();
        throw AuthException(
          'Akun ini terdaftar sebagai ${user.role.label}. '
          'Ubah switcher peran terlebih dahulu.',
        );
      }

      return AuthResult(
        token: session.accessToken,
        user: user,
      );
    } on sb.AuthException catch (e) {
      throw AuthException(_translateAuthError(e.message));
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Terjadi kesalahan saat masuk: $e');
    }
  }

  Future<AuthResult> register({
    required String name,
    required String nikOrPassport,
    required String email,
    required String phone,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (name.trim().length < 3) {
      throw const AuthException('Nama lengkap minimal 3 karakter.');
    }
    if (nikOrPassport.trim().length < 6) {
      throw const AuthException('NIK atau nomor paspor minimal 6 karakter.');
    }
    if (!normalizedEmail.contains('@')) {
      throw const AuthException('Format email belum valid.');
    }
    if (phone.trim().length < 9) {
      throw const AuthException('Nomor HP/WhatsApp minimal 9 digit.');
    }
    if (password.length < 8) {
      throw const AuthException('Kata sandi minimal 8 karakter.');
    }

    try {
      final response = await _client.auth.signUp(
        email: normalizedEmail,
        password: password,
        data: {
          'full_name': name.trim(),
          'role': UserRole.peserta.name,
          'nik_or_passport': nikOrPassport.trim().toUpperCase(),
          'phone': phone.trim(),
          'active_pos_code': 'POS-01',
        },
      );

      final sbUser = response.user;
      if (sbUser == null) {
        throw const AuthException('Pendaftaran gagal. Silakan coba lagi.');
      }

      final session = response.session;
      if (session == null) {
        // Muncul jika "Confirm Email" di Supabase Auth masih aktif
        throw const AuthException(
          'Pendaftaran berhasil! Silakan cek email untuk verifikasi akun sebelum masuk.',
        );
      }

      final user = UserModel(
        id: sbUser.id,
        name: name.trim(),
        email: normalizedEmail,
        role: UserRole.peserta,
        nikOrPassport: nikOrPassport.trim().toUpperCase(),
        phone: phone.trim(),
        activePosCode: 'POS-01',
        createdAt: DateTime.tryParse(sbUser.createdAt) ?? DateTime.now(),
      );

      return AuthResult(
        token: session.accessToken,
        user: user,
      );
    } on sb.AuthException catch (e) {
      throw AuthException(_translateAuthError(e.message));
    } on AuthException {
      rethrow;
    } catch (e) {
      throw AuthException('Terjadi kesalahan saat mendaftar: $e');
    }
  }

  Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Tetap biarkan proses hapus sesi lokal di AuthProvider berjalan
    }
  }

  UserModel _mapProfileToUserModel({
    required User sbUser,
    required Map<String, dynamic>? profile,
    required UserRole fallbackRole,
  }) {
    final roleString = (profile?['role'] as String?) ?? fallbackRole.name;
    final parsedRole = roleString == UserRole.petugas.name
        ? UserRole.petugas
        : UserRole.peserta;

    return UserModel(
      id: sbUser.id,
      name: (profile?['full_name'] as String?)?.trim().isNotEmpty == true
          ? profile!['full_name'] as String
          : (sbUser.userMetadata?['full_name'] as String?) ??
              _deriveDisplayName(sbUser.email ?? 'Pengguna'),
      email: sbUser.email ?? '',
      role: parsedRole,
      nikOrPassport: (profile?['nik_or_passport'] as String?) ??
          (sbUser.userMetadata?['nik_or_passport'] as String?) ??
          '',
      phone: (profile?['phone'] as String?) ??
          (sbUser.userMetadata?['phone'] as String?) ??
          '',
      activePosCode: (profile?['active_pos_code'] as String?) ?? 'POS-01',
      createdAt: profile?['created_at'] != null
          ? DateTime.tryParse(profile!['created_at'] as String) ?? DateTime.now()
          : DateTime.tryParse(sbUser.createdAt) ?? DateTime.now(),
    );
  }

  String _translateAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau kata sandi salah.';
    }
    if (lower.contains('user already registered')) {
      return 'Email ini sudah terdaftar. Silakan langsung masuk.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Cek kotak masuk email kamu.';
    }
    return message;
  }

  String _deriveDisplayName(String email) {
    final localPart = email.split('@').first;
    final words = localPart
        .split(RegExp(r'[._-]+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .toList();
    return words.isEmpty ? 'Pengguna SiKekar' : words.join(' ');
  }
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}
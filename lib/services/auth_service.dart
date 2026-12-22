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

/// Stub layanan autentikasi SiKekar (mode simulasi lokal sebelum integrasi API).
class AuthService {
  static String get apiBaseUrl {
    if (dotenv.isInitialized) {
      return dotenv.env['API_BASE_URL'] ?? 'http://localhost:8000/api';
    }
    return 'http://localhost:8000/api';
  }

  static const testPesertaEmail = 'peserta@bkkcilacap.go.id';
  static const testPesertaPassword = 'Peserta123!';
  static const testPetugasEmail = 'petugas@bkkcilacap.go.id';
  static const testPetugasPassword = 'Petugas123!';

  final Map<String, ({UserModel user, String password})> _registeredUsers = {
    testPesertaEmail: (
      user: UserModel(
        id: 'usr-pst-001',
        name: 'Raka Pratama',
        email: testPesertaEmail,
        role: UserRole.peserta,
        nikOrPassport: '3301121405980003',
        phone: '081228450911',
        activePosCode: 'POS-01',
        createdAt: DateTime(2026, 12, 18),
      ),
      password: testPesertaPassword,
    ),
    testPetugasEmail: (
      user: UserModel(
        id: 'usr-ptg-001',
        name: 'dr. Nadia Kusuma',
        email: testPetugasEmail,
        role: UserRole.petugas,
        nikOrPassport: '199104192019022001',
        phone: '081126094402',
        activePosCode: 'POS-01',
        createdAt: DateTime(2026, 12, 10),
      ),
      password: testPetugasPassword,
    ),
  };

  Future<AuthResult> login({
    required String email,
    required String password,
    required UserRole selectedRole,
  }) async {
    // TODO(api): Hubungkan ke POST $apiBaseUrl/auth/login dan simpan token JWT resmi.
    await Future<void>.delayed(const Duration(milliseconds: 280));

    final normalizedEmail = email.trim().toLowerCase();
    if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
      throw const AuthException('Format email belum valid.');
    }
    if (password.trim().length < 6) {
      throw const AuthException('Kata sandi minimal 6 karakter.');
    }

    final existing = _registeredUsers[normalizedEmail];
    if (existing != null) {
      if (existing.password != password) {
        throw const AuthException('Kata sandi tidak cocok untuk akun uji tersebut.');
      }
      if (existing.user.role != selectedRole) {
        throw AuthException(
          'Akun ini terdaftar sebagai ${existing.user.role.label}. '
          'Ubah switcher peran terlebih dahulu.',
        );
      }
      return AuthResult(
        token: _generateSimToken(existing.user),
        user: existing.user,
      );
    }

    final derivedName = _deriveDisplayName(normalizedEmail);
    final simulatedUser = UserModel(
      id: 'usr-${selectedRole.name}-${normalizedEmail.hashCode.abs() % 900 + 100}',
      name: derivedName,
      email: normalizedEmail,
      role: selectedRole,
      nikOrPassport: selectedRole == UserRole.peserta
          ? '3301082103960004'
          : '198911032018011002',
      phone: '081391004422',
      activePosCode: 'POS-01',
      createdAt: DateTime.now(),
    );

    return AuthResult(
      token: _generateSimToken(simulatedUser),
      user: simulatedUser,
    );
  }

  Future<AuthResult> register({
    required String name,
    required String nikOrPassport,
    required String email,
    required String phone,
    required String password,
  }) async {
    // TODO(api): Hubungkan ke POST $apiBaseUrl/auth/register.
    await Future<void>.delayed(const Duration(milliseconds: 300));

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

    final user = UserModel(
      id: 'usr-pst-${DateTime.now().millisecondsSinceEpoch % 10000}',
      name: name.trim(),
      email: normalizedEmail,
      role: UserRole.peserta,
      nikOrPassport: nikOrPassport.trim().toUpperCase(),
      phone: phone.trim(),
      activePosCode: 'POS-01',
      createdAt: DateTime.now(),
    );

    _registeredUsers[normalizedEmail] = (user: user, password: password);

    return AuthResult(
      token: _generateSimToken(user),
      user: user,
    );
  }

  Future<void> logout() async {
    // TODO(api): Panggil POST $apiBaseUrl/auth/logout sebelum hapus sesi lokal.
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  String _generateSimToken(UserModel user) {
    final epoch = DateTime.now().millisecondsSinceEpoch.toRadixString(36);
    return 'skk_sim_${user.role.name}_${user.id}_$epoch';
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

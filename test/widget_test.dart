import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sikekar_proto/core/security/token_storage.dart';
import 'package:sikekar_proto/main.dart';
import 'package:sikekar_proto/models/user_model.dart';
import 'package:sikekar_proto/providers/auth_provider.dart';
import 'package:sikekar_proto/providers/theme_provider.dart';
import 'package:sikekar_proto/services/auth_service.dart';
import 'package:sikekar_proto/services/screening_service.dart';

class _FakeAuthService extends AuthService {
  @override
  Future<AuthResult> login({
    required String email,
    required String password,
    required UserRole selectedRole,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final isPetugas = selectedRole == UserRole.petugas;
    return AuthResult(
      token: 'fake-test-token-${selectedRole.name}',
      user: UserModel(
        id: isPetugas ? 'test-petugas-id' : 'test-peserta-id',
        name: isPetugas ? 'dr. Nadia Kusuma' : 'Raka Pratama',
        email: normalizedEmail,
        role: selectedRole,
        nikOrPassport: isPetugas ? '198801012015032001' : '3301010101900003',
        phone: '081234567890',
        activePosCode: 'POS-01',
        createdAt: DateTime(2026, 1, 1),
      ),
    );
  }

  @override
  Future<AuthResult> register({
    required String name,
    required String nikOrPassport,
    required String email,
    required String phone,
    required String password,
  }) async {
    return AuthResult(
      token: 'fake-register-token',
      user: UserModel(
        id: 'test-register-id',
        name: name.trim(),
        email: email.trim().toLowerCase(),
        role: UserRole.peserta,
        nikOrPassport: nikOrPassport.trim().toUpperCase(),
        phone: phone.trim(),
        activePosCode: 'POS-01',
        createdAt: DateTime(2026, 1, 1),
      ),
    );
  }

  @override
  Future<void> logout() async {}
}

Future<({
  AuthProvider auth,
  ThemeProvider theme,
  ScreeningService screening,
})> _createInitializedDeps() async {
  final storage = TokenStorage(useMemoryOnly: true);
  final auth = AuthProvider(
    authService: _FakeAuthService(),
    tokenStorage: storage,
  );
  final theme = ThemeProvider(tokenStorage: storage);
  final screening = ScreeningService();
  await auth.restoreSession();
  await theme.loadTheme();
  return (auth: auth, theme: theme, screening: screening);
}

Future<void> _pumpFrames(WidgetTester tester, [int count = 6]) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Render LoginScreen di viewport 360px & isi data uji Peserta',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final deps = await _createInitializedDeps();

    await tester.pumpWidget(
      SiKekarApp(
        authProvider: deps.auth,
        themeProvider: deps.theme,
        screeningService: deps.screening,
      ),
    );
    await _pumpFrames(tester, 4);

    expect(find.text('SiKekar'), findsOneWidget);
    expect(find.text('Masuk ke Portal'), findsWidgets);

    await tester.ensureVisible(find.text('Peserta').last);
    await tester.tap(find.text('Peserta').last);
    await _pumpFrames(tester, 2);

    expect(find.text(AuthService.testPesertaEmail), findsOneWidget);
  });

  testWidgets(
      'LoginScreen responsif tanpa overflow di 768px, 1280px, 1440px, dan 1920px',
      (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));

    for (final size in const [
      Size(768, 1024),
      Size(1280, 800),
      Size(1440, 900),
      Size(1920, 1080),
    ]) {
      await tester.binding.setSurfaceSize(size);
      final deps = await _createInitializedDeps();

      await tester.pumpWidget(
        SiKekarApp(
          authProvider: deps.auth,
          themeProvider: deps.theme,
          screeningService: deps.screening,
        ),
      );
      await _pumpFrames(tester, 4);

      expect(find.text('Masuk ke Portal'), findsWidgets);
      if (size.width >= 1080) {
        expect(
          find.text('BALAI KEKARANTINAAN KESEHATAN CILACAP'),
          findsOneWidget,
        );
      }
    }
  });

  testWidgets('RegisterScreen progress ring 00/05 -> 05/05', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final deps = await _createInitializedDeps();

    await tester.pumpWidget(
      SiKekarApp(
        authProvider: deps.auth,
        themeProvider: deps.theme,
        screeningService: deps.screening,
      ),
    );
    await _pumpFrames(tester, 4);

    await tester.ensureVisible(find.text('Daftar Akun'));
    await _pumpFrames(tester, 1);
    await tester.tap(find.text('Daftar Akun'));
    await _pumpFrames(tester, 6);

    expect(find.text('Registrasi Paspor Peserta'), findsOneWidget);
    expect(find.text('00 / 05'), findsOneWidget);

    await tester.tap(find.text('Isi data uji'));
    await _pumpFrames(tester, 4);

    expect(find.text('05 / 05'), findsOneWidget);
  });

  testWidgets(
      'Route guard, PesertaHomeScreen 360px-1920px & Tiket QR 3D flip berfungsi',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final deps = await _createInitializedDeps();

    await tester.pumpWidget(
      SiKekarApp(
        authProvider: deps.auth,
        themeProvider: deps.theme,
        screeningService: deps.screening,
      ),
    );
    await _pumpFrames(tester, 4);

    await tester.ensureVisible(find.text('Peserta').last);
    await tester.tap(find.text('Peserta').last);
    await _pumpFrames(tester, 2);

    await tester.ensureVisible(find.text('Masuk ke Portal').last);
    await tester.tap(find.text('Masuk ke Portal').last);
    await _pumpFrames(tester, 8);

    expect(find.text('SiKekar · Peserta'), findsOneWidget);

    // Uji route guard: peserta diblokir dari /petugas -> kembali ke /peserta
    final ctx = tester.element(find.text('SiKekar · Peserta'));
    ctx.go('/petugas');
    await _pumpFrames(tester, 5);
    expect(find.text('SiKekar · Peserta'), findsOneWidget);

    // Uji tab Tiket QR & 3D flip
    await tester.tap(find.text('Tiket QR').last);
    await _pumpFrames(tester, 5);
    expect(find.text('PASPOR KEKARANTINAAN BKK'), findsOneWidget);
    expect(find.text('BKK-P01-4821'), findsWidgets);

    await tester.ensureVisible(find.text('Balik Kartu'));
    await _pumpFrames(tester, 1);
    await tester.tap(find.text('Balik Kartu'));
    await _pumpFrames(tester, 7);
    expect(find.text('KETENTUAN & PRIVASI PASPOR'), findsOneWidget);

    // Uji responsif tablet & desktop tanpa overflow
    for (final size in const [
      Size(768, 1024),
      Size(1280, 800),
      Size(1440, 900),
      Size(1920, 1080),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await _pumpFrames(tester, 4);
      expect(find.text('BKK-P01-4821'), findsWidgets);
    }
  });

  testWidgets(
      'Login Petugas, verifikasi QR dengan snackbar Undo, & Antrean Master-Detail',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final deps = await _createInitializedDeps();

    await tester.pumpWidget(
      SiKekarApp(
        authProvider: deps.auth,
        themeProvider: deps.theme,
        screeningService: deps.screening,
      ),
    );
    await _pumpFrames(tester, 4);

    await tester.ensureVisible(find.text('Petugas').last);
    await tester.tap(find.text('Petugas').last);
    await _pumpFrames(tester, 2);

    await tester.ensureVisible(find.text('Masuk ke Portal').last);
    await tester.tap(find.text('Masuk ke Portal').last);
    await _pumpFrames(tester, 8);

    expect(find.text('SiKekar · Petugas BKK'), findsOneWidget);

    await tester.tap(find.text('Pindai QR'));
    await _pumpFrames(tester, 5);

    await tester.ensureVisible(find.text('BKK-P01-4821'));
    await _pumpFrames(tester, 1);
    await tester.tap(find.text('BKK-P01-4821'));
    await _pumpFrames(tester, 3);

    await tester.ensureVisible(find.text('Simpan Verifikasi Tiket'));
    await _pumpFrames(tester, 1);
    await tester.tap(find.text('Simpan Verifikasi Tiket'));
    await _pumpFrames(tester, 6);

    expect(find.text('Urungkan'), findsOneWidget);

    // Uji desktop 1280px, 1440px, 1920px Master-Detail Antrean
    for (final size in const [
      Size(768, 1024),
      Size(1280, 800),
      Size(1440, 900),
      Size(1920, 1080),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await _pumpFrames(tester, 3);
      await tester.tap(find.text('Antrean').first);
      await _pumpFrames(tester, 4);
      if (size.width >= 1080) {
        expect(find.text('INSPECTOR DETAIL PESERTA'), findsOneWidget);
      }
    }
  });
}

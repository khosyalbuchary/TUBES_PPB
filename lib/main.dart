import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/routes/app_router.dart';
import 'core/security/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'services/auth_service.dart';
import 'services/screening_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Aman di Chrome Web, mode privat, maupun lingkungan test tanpa .env.
  }

  final supabaseUrl = dotenv.env['SUPABASE_URL'] ?? '';
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
  if (supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty) {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }
  
  final tokenStorage = TokenStorage();
  final authService = AuthService();
  final screeningService = ScreeningService();
  final authProvider = AuthProvider(
    authService: authService,
    tokenStorage: tokenStorage,
  );
  final themeProvider = ThemeProvider(tokenStorage: tokenStorage);

  await Future.wait([
    authProvider.restoreSession(),
    themeProvider.loadTheme(),
  ]);

  runApp(
    SiKekarApp(
      authProvider: authProvider,
      themeProvider: themeProvider,
      screeningService: screeningService,
    ),
  );
}

class SiKekarApp extends StatefulWidget {
  const SiKekarApp({
    super.key,
    this.authProvider,
    this.themeProvider,
    this.screeningService,
  });

  final AuthProvider? authProvider;
  final ThemeProvider? themeProvider;
  final ScreeningService? screeningService;

  @override
  State<SiKekarApp> createState() => _SiKekarAppState();
}

class _SiKekarAppState extends State<SiKekarApp> {
  late final TokenStorage _tokenStorage = TokenStorage();
  late final AuthProvider _authProvider;
  late final ThemeProvider _themeProvider;
  late final ScreeningService _screeningService;
  late final AppRouter _appRouter;
  late final bool _ownsAuth;
  late final bool _ownsTheme;
  late final bool _ownsScreening;

  @override
  void initState() {
    super.initState();
    _ownsAuth = widget.authProvider == null;
    _ownsTheme = widget.themeProvider == null;
    _ownsScreening = widget.screeningService == null;

    _authProvider = widget.authProvider ??
        AuthProvider(
          authService: AuthService(),
          tokenStorage: _tokenStorage,
        );
    if (_ownsAuth && !_authProvider.isInitialized) {
      _authProvider.restoreSession();
    }

    _themeProvider =
        widget.themeProvider ?? ThemeProvider(tokenStorage: _tokenStorage);
    if (_ownsTheme) {
      _themeProvider.loadTheme();
    }

    _screeningService = widget.screeningService ?? ScreeningService();
    _appRouter = AppRouter(authProvider: _authProvider);
  }

  @override
  void dispose() {
    if (_ownsAuth) _authProvider.dispose();
    if (_ownsTheme) _themeProvider.dispose();
    if (_ownsScreening) _screeningService.dispose();
    _appRouter.router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<ThemeProvider>.value(value: _themeProvider),
        ChangeNotifierProvider<ScreeningService>.value(value: _screeningService),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp.router(
            title: 'SiKekar — BKK Cilacap',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: theme.themeMode,
            themeAnimationDuration: const Duration(milliseconds: 240),
            themeAnimationCurve: Curves.easeOutCubic,
            routerConfig: _appRouter.router,
          );
        },
      ),
    );
  }
}

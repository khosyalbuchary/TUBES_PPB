import 'package:flutter/foundation.dart';

import '../core/security/token_storage.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

/// State autentikasi dan pemulihan sesi pengguna dari TokenStorage.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this._authService,
    required this._tokenStorage,
  });

  final AuthService _authService;
  final TokenStorage _tokenStorage;

  bool _isInitialized = false;
  bool _isLoading = false;
  UserModel? _user;
  String? _token;
  String? _errorMessage;

  bool get isInitialized => _isInitialized;
  bool get isLoading => _isLoading;
  UserModel? get user => _user;
  String? get token => _token;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null && _token != null && _token!.isNotEmpty;
  String get maskedToken => TokenStorage.maskToken(_token);

  Future<void> restoreSession() async {
    try {
      final storedToken = await _tokenStorage.readToken();
      final storedUser = await _tokenStorage.readUser();
      if (storedToken != null && storedToken.isNotEmpty && storedUser != null) {
        _token = storedToken;
        _user = storedUser;
      }
    } finally {
      _isInitialized = true;
      notifyListeners();
    }
  }

  Future<bool> login({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.login(
        email: email,
        password: password,
        selectedRole: role,
      );
      _token = result.token;
      _user = result.user;
      await _tokenStorage.saveSession(token: result.token, user: result.user);
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kendala saat masuk. Silakan coba kembali.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String nikOrPassport,
    required String email,
    required String phone,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.register(
        name: name,
        nikOrPassport: nikOrPassport,
        email: email,
        phone: phone,
        password: password,
      );
      _token = result.token;
      _user = result.user;
      await _tokenStorage.saveSession(token: result.token, user: result.user);
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message;
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'Gagal mendaftarkan akun simulasi.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> updateActivePos(String posCode) async {
    final current = _user;
    if (current == null || current.activePosCode == posCode) return;
    final updated = current.copyWith(activePosCode: posCode);
    _user = updated;
    await _tokenStorage.saveUser(updated);
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    await _authService.logout();
    await _tokenStorage.clearSession();
    _token = null;
    _user = null;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}

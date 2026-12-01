import 'package:flutter/foundation.dart';
import '../../shared/models/api_models.dart';
import '../../modules/auth/data/auth_api.dart';
import '../network/api_client.dart';
import '../network/api_error.dart';
import '../security/biometric_service.dart';
import '../storage/secure_storage_service.dart';

class AuthSession {
  final String correo;
  final String rol;
  final int? clienteId;
  final String? nombreCliente;
  final String? numeroCuentaPrincipal;
  final double? saldoDisponible;
  final String? sessionId;

  const AuthSession({
    required this.correo,
    required this.rol,
    this.clienteId,
    this.nombreCliente,
    this.numeroCuentaPrincipal,
    this.saldoDisponible,
    this.sessionId,
  });

  factory AuthSession.fromLoginResponse(LoginResponseModel dto) {
    return AuthSession(
      correo: dto.correo,
      rol: dto.rol.isEmpty ? 'CLIENTE' : dto.rol,
      clienteId: dto.clienteId,
      nombreCliente: dto.nombreCliente,
      numeroCuentaPrincipal: dto.numeroCuentaPrincipal,
      saldoDisponible: dto.saldoDisponible,
      sessionId: dto.sessionId,
    );
  }
}

class AuthProvider extends ChangeNotifier {
  final ApiClient apiClient;
  final AuthApi authApi;
  final SecureStorageService secureStorage;
  final BiometricService biometricService;

  AuthSession? _session;
  bool _isLoading = true;
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;
  bool _isLocked = false;
  bool _isAuthenticatingBiometrics = false;
  DateTime? _pausedAt;
  String? _sessionNotice;

  AuthProvider({
    required this.apiClient,
    required this.authApi,
    required this.secureStorage,
    required this.biometricService,
  }) {
    apiClient.onUnauthorized = (msg) {
      unawaitedClearLocalSession(notice: msg);
    };
  }

  AuthSession? get session => _session;
  bool get isAuthenticated => _session != null;
  bool get isLoading => _isLoading;
  bool get isAdmin => _session?.rol == 'ADMIN';
  bool get biometricEnabled => _biometricEnabled;
  bool get biometricAvailable => _biometricAvailable;
  bool get isLocked => _isLocked && _session != null;
  String? get sessionNotice => _sessionNotice;

  void consumeSessionNotice() {
    _sessionNotice = null;
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();
    try {
      _biometricAvailable = await biometricService.isAvailable();
      _biometricEnabled = await secureStorage.isBiometricEnabled();
      final savedToken = await secureStorage.readToken();
      if (savedToken == null || savedToken.isEmpty) {
        apiClient.clearSessionToken();
        _session = null;
      } else {
        apiClient.setSessionToken(savedToken, active: true);
        final data = await authApi.getSessionState();
        _session = AuthSession.fromLoginResponse(data);
        if (_biometricEnabled && _biometricAvailable) {
          _isLocked = true;
        }
      }
    } catch (e) {
      final info = extractApiError(e);
      if (info.status == 401 || info.status == 403) {
        _sessionNotice = info.message.isNotEmpty
            ? info.message
            : 'Tu sesión expiró o fue iniciada en otro dispositivo.';
      }
      await secureStorage.deleteToken();
      apiClient.clearSessionToken();
      _session = null;
      _isLocked = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setAuthenticatedSession(LoginResponseModel data) async {
    final token = data.token;
    if (token != null && token.isNotEmpty) {
      await secureStorage.saveToken(token);
      apiClient.setSessionToken(token, active: true);
    }
    _session = AuthSession.fromLoginResponse(data);
    _isLocked = false;
    _sessionNotice = null;
    notifyListeners();
  }

  Future<void> refreshSession() async {
    try {
      final data = await authApi.getSessionState();
      _session = AuthSession.fromLoginResponse(data);
      notifyListeners();
    } catch (e) {
      final info = extractApiError(e);
      if (info.status == 401 || info.status == 403) {
        await clearLocalSession(
          notice: info.message.isNotEmpty
              ? info.message
              : 'Tu sesión expiró o fue iniciada en otro dispositivo.',
        );
      }
    }
  }

  void onAppPaused() {
    if (_isAuthenticatingBiometrics) return;
    if (_session != null) {
      _pausedAt = DateTime.now();
    }
  }

  Future<void> onAppResumed() async {
    if (_session == null || _isAuthenticatingBiometrics) return;
    if (_biometricEnabled &&
        _biometricAvailable &&
        _pausedAt != null &&
        DateTime.now().difference(_pausedAt!).inSeconds >= 10) {
      _isLocked = true;
      _pausedAt = null;
      notifyListeners();
      return;
    }
    _pausedAt = null;
    if (_isLocked) return;
    await refreshSession();
  }

  Future<bool> unlockWithBiometrics() async {
    if (_isAuthenticatingBiometrics) return false;
    _isAuthenticatingBiometrics = true;
    try {
      final ok = await biometricService.authenticate(
        reason: 'Desbloquea tu sesión de GestoPago',
      );
      if (ok) {
        _isLocked = false;
        notifyListeners();
        await refreshSession();
      }
      return ok;
    } finally {
      _isAuthenticatingBiometrics = false;
    }
  }

  Future<bool> setBiometricEnabled(bool enabled) async {
    if (enabled) {
      _isAuthenticatingBiometrics = true;
      bool ok;
      try {
        ok = await biometricService.authenticate(
          reason: 'Confirma tu biometría o PIN del dispositivo para activarlo',
        );
      } finally {
        _isAuthenticatingBiometrics = false;
      }
      if (!ok) return false;
    }
    _biometricEnabled = enabled;
    if (!enabled) _isLocked = false;
    await secureStorage.setBiometricEnabled(enabled);
    notifyListeners();
    return true;
  }

  Future<void> logout() async {
    try {
      if (_session != null) {
        await authApi.logout();
      }
    } catch (_) {}
    await clearLocalSession();
  }

  Future<void> clearLocalSession({String? notice}) async {
    _isLoading = false;
    _session = null;
    _isLocked = false;
    _sessionNotice = notice;
    apiClient.clearSessionToken();
    notifyListeners();
    await secureStorage.deleteToken();
  }

  void unawaitedClearLocalSession({String? notice}) {
    clearLocalSession(notice: notice);
  }
}

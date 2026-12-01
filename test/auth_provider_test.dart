import 'package:flutter_test/flutter_test.dart';
import 'package:gesto_pago_movil/core/auth/auth_provider.dart';
import 'package:gesto_pago_movil/core/network/api_client.dart';
import 'package:gesto_pago_movil/core/network/api_error.dart';
import 'package:gesto_pago_movil/core/security/biometric_service.dart';
import 'package:gesto_pago_movil/core/storage/secure_storage_service.dart';
import 'package:gesto_pago_movil/modules/auth/data/auth_api.dart';
import 'package:gesto_pago_movil/shared/models/api_models.dart';

class _FakeSecureStorage extends SecureStorageService {
  String? _token;
  bool _bio = false;

  @override
  Future<void> saveToken(String token) async => _token = token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> deleteToken() async => _token = null;

  @override
  Future<void> setBiometricEnabled(bool enabled) async => _bio = enabled;

  @override
  Future<bool> isBiometricEnabled() async => _bio;
}

class _FakeBiometric extends BiometricService {
  bool available = false;
  bool authResult = true;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate({String reason = ''}) async => authResult;
}

class _FakeAuthApi extends AuthApi {
  Object? sessionError;
  int sessionCalls = 0;
  bool logoutCalled = false;

  _FakeAuthApi(super.client);

  @override
  Future<LoginResponseModel> getSessionState() async {
    sessionCalls++;
    if (sessionError != null) {
      throw sessionError!;
    }
    return const LoginResponseModel(
      correo: 'cliente@gestopago.mx',
      rol: 'CLIENTE',
      nombreCliente: 'Uriel Yáñez',
      numeroCuentaPrincipal: '5734100099',
      saldoDisponible: 1200,
    );
  }

  @override
  Future<void> logout() async {
    logoutCalled = true;
  }
}

void main() {
  test('AuthProvider guarda token seguro, expulsa en 401 y limpia en logout',
      () async {
    final client = ApiClient(baseUrl: 'http://localhost:8081');
    final storage = _FakeSecureStorage();
    final api = _FakeAuthApi(client);
    final auth = AuthProvider(
      apiClient: client,
      authApi: api,
      secureStorage: storage,
      biometricService: _FakeBiometric(),
    );

    await auth.setAuthenticatedSession(
      const LoginResponseModel(
        token: 'jwt-movil-123',
        correo: 'cliente@gestopago.mx',
        rol: 'CLIENTE',
        plataforma: 'MOVIL',
      ),
    );

    expect(auth.isAuthenticated, isTrue);
    expect(await storage.readToken(), 'jwt-movil-123');

    // Simula corte temporal de red (status 0): NO debe expulsar la sesión
    api.sessionError = const ApiErrorInfo(
      status: 0,
      message: 'Error temporal de red',
    );
    await auth.refreshSession();
    expect(auth.isAuthenticated, isTrue);

    // Simula timeout 504: NO debe expulsar la sesión
    api.sessionError = const ApiErrorInfo(
      status: 504,
      message: 'Timeout',
    );
    await auth.refreshSession();
    expect(auth.isAuthenticated, isTrue);

    // Simula que otra plataforma (WEB) tomó la sesión y /auth/sesion responde 401
    api.sessionError = const ApiErrorInfo(
      status: 401,
      message: 'Tu sesión fue iniciada desde WEB.',
    );
    await auth.onAppResumed();

    expect(auth.isAuthenticated, isFalse);
    expect(await storage.readToken(), isNull);
    expect(auth.sessionNotice, 'Tu sesión fue iniciada desde WEB.');

    api.sessionError = null;
    await auth.setAuthenticatedSession(
      const LoginResponseModel(
        token: 'jwt-movil-456',
        correo: 'cliente@gestopago.mx',
        rol: 'CLIENTE',
      ),
    );
    await auth.logout();
    expect(api.logoutCalled, isTrue);
    expect(auth.isAuthenticated, isFalse);
    expect(await storage.readToken(), isNull);
  });

  test('initialize conserva aviso en 401 y mantiene preferencia de huella intacta',
      () async {
    final client = ApiClient(baseUrl: 'http://localhost:8081');
    final storage = _FakeSecureStorage();
    await storage.saveToken('token-viejo');
    await storage.setBiometricEnabled(true);

    final bio = _FakeBiometric()..available = true;
    final api = _FakeAuthApi(client)
      ..sessionError = const ApiErrorInfo(
        status: 401,
        message: 'Tu sesión fue cerrada al iniciar en Web.',
      );

    final auth = AuthProvider(
      apiClient: client,
      authApi: api,
      secureStorage: storage,
      biometricService: bio,
    );

    await auth.initialize();

    expect(auth.isAuthenticated, isFalse);
    expect(auth.sessionNotice, 'Tu sesión fue cerrada al iniciar en Web.');
    expect(auth.biometricEnabled, isTrue);
    expect(await storage.isBiometricEnabled(), isTrue);

    // Tras forzar nuevo login, la huella sigue activa sin perder su preferencia
    api.sessionError = null;
    await auth.setAuthenticatedSession(
      const LoginResponseModel(
        token: 'token-nuevo',
        correo: 'cliente@gestopago.mx',
        rol: 'CLIENTE',
      ),
    );
    expect(auth.isAuthenticated, isTrue);
    expect(auth.biometricEnabled, isTrue);
  });

  test('unlockWithBiometrics valida sesión solo al desbloquear y no interfiere con onAppResumed',
      () async {
    final client = ApiClient(baseUrl: 'http://localhost:8081');
    final storage = _FakeSecureStorage();
    await storage.saveToken('token-ok');
    await storage.setBiometricEnabled(true);

    final bio = _FakeBiometric()
      ..available = true
      ..authResult = true;
    final api = _FakeAuthApi(client);

    final auth = AuthProvider(
      apiClient: client,
      authApi: api,
      secureStorage: storage,
      biometricService: bio,
    );

    await auth.initialize();
    expect(auth.isLocked, isTrue);
    final callsAfterInit = api.sessionCalls;

    // Si onAppResumed corre mientras está bloqueado, no hace refresh en paralelo
    await auth.onAppResumed();
    expect(api.sessionCalls, callsAfterInit);

    // Al desbloquear con huella, desbloquea y luego valida /auth/sesion
    final unlocked = await auth.unlockWithBiometrics();
    expect(unlocked, isTrue);
    expect(auth.isLocked, isFalse);
    expect(api.sessionCalls, callsAfterInit + 1);
  });
}

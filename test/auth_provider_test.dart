import 'package:flutter_test/flutter_test.dart';
import 'package:gesto_pago_movil/core/auth/auth_provider.dart';
import 'package:gesto_pago_movil/core/network/api_client.dart';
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
  @override
  Future<bool> isAvailable() async => false;

  @override
  Future<bool> authenticate({String reason = ''}) async => true;
}

class _FakeAuthApi extends AuthApi {
  bool failSession = false;
  bool logoutCalled = false;

  _FakeAuthApi(super.client);

  @override
  Future<LoginResponseModel> getSessionState() async {
    if (failSession) {
      throw Exception('Sesión expirada');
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
  test('AuthProvider guarda token seguro, expulsa en sesión duplicada y limpia en logout',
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

    // Simula que otra plataforma (WEB) tomó la sesión y /auth/sesion falla al reanudar
    api.failSession = true;
    await auth.onAppResumed();

    expect(auth.isAuthenticated, isFalse);
    expect(await storage.readToken(), isNull);
    expect(auth.sessionNotice, isNotNull);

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
}

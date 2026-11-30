import 'package:flutter_test/flutter_test.dart';
import 'package:gesto_pago_movil/core/network/api_client.dart';
import 'package:gesto_pago_movil/core/security/biometric_service.dart';
import 'package:gesto_pago_movil/core/storage/secure_storage_service.dart';
import 'package:gesto_pago_movil/main.dart';

class _TestSecureStorage extends SecureStorageService {
  @override
  Future<String?> readToken() async => null;

  @override
  Future<void> saveToken(String token) async {}

  @override
  Future<void> deleteToken() async {}

  @override
  Future<bool> isBiometricEnabled() async => false;

  @override
  Future<void> setBiometricEnabled(bool enabled) async {}
}

class _TestBiometric extends BiometricService {
  @override
  Future<bool> isAvailable() async => false;
}

void main() {
  testWidgets('GestoPagoApp muestra pantalla de inicio de sesión',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      GestoPagoApp(
        apiClient: ApiClient(baseUrl: 'http://localhost:8081'),
        secureStorage: _TestSecureStorage(),
        biometricService: _TestBiometric(),
        autoInitialize: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Paso 1: Credenciales'), findsOneWidget);
  });
}

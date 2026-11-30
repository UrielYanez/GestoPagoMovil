import 'package:flutter_test/flutter_test.dart';
import 'package:gesto_pago_movil/core/validation/validators.dart';

void main() {
  group('GpValidators paridad con GestoPagoWeb', () {
    test('SEXO_OPTIONS contiene exactamente 4 opciones sin duplicados', () {
      expect(GpValidators.sexoOptions.length, 4);
      expect(
        GpValidators.sexoOptions.map((e) => e.id).toList(),
        ['MASCULINO', 'FEMENINO', 'OTRO', 'PREFIERO_NO_DECIRLO'],
      );
    });

    test('sanitizePayload recorta espacios excepto en contraseñas', () {
      final result = GpValidators.sanitizePayload({
        'correo': '  user@test.com  ',
        'password': '  Secret#1  ',
        'nuevaPassword': '  Other#2 ',
      }) as Map<String, dynamic>;

      expect(result['correo'], 'user@test.com');
      expect(result['password'], '  Secret#1  ');
      expect(result['nuevaPassword'], '  Other#2 ');
    });

    test('formatThousandsInput formatea miles con comas y conserva decimales', () {
      expect(GpValidators.formatThousandsInput('10000'), '10,000');
      expect(GpValidators.formatThousandsInput('1250000.55'), '1,250,000.55');
      expect(GpValidators.validatePositiveNumber('15,000.75', 'Ingreso'), isNull);
    });

    test('validateDepositAmount respeta rango 1 a 50000 MXN', () {
      expect(GpValidators.validateDepositAmount('0.50'), isNotNull);
      expect(GpValidators.validateDepositAmount('50,001'), isNotNull);
      expect(GpValidators.validateDepositAmount('2,500.50'), isNull);
    });

    test('validatePaymentInput valida recarga, servicio y monto abierto', () {
      final recargaErr = GpValidators.validatePaymentInput(
        numeroCuenta: '5734100099',
        tipoOperacion: 'RECARGA',
        esMontoVariable: false,
        precioCatalogo: 100,
        montoIngresado: '',
        telefono: '123',
        referencia: '',
      );
      expect(recargaErr['telefono'], isNotNull);

      final servicioOk = GpValidators.validatePaymentInput(
        numeroCuenta: '5734100099',
        tipoOperacion: 'PAGO_SERVICIO',
        esMontoVariable: true,
        precioCatalogo: 10,
        montoIngresado: '150.50',
        telefono: '',
        referencia: '99887766',
      );
      expect(servicioOk, isEmpty);
    });
  });
}

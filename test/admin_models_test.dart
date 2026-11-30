import 'package:flutter_test/flutter_test.dart';
import 'package:gesto_pago_movil/shared/models/api_models.dart';
import 'package:gesto_pago_movil/shared/utils/formatters.dart';

void main() {
  group('Admin models & role formatting', () {
    test('AdminResumenModel.fromJson parses global KPIs', () {
      final resumen = AdminResumenModel.fromJson({
        'totalClientes': 18,
        'clientesActivos': 16,
        'totalUsuarios': 20,
        'totalAdmins': 2,
        'totalCuentas': 24,
        'saldoGlobalCuentas': 125400.50,
        'totalTransacciones': 92,
        'transaccionesExitosas': 80,
        'transaccionesRechazadas': 10,
        'transaccionesPendientes': 2,
        'totalProductos': 410,
        'catalogoDisponible': true,
      });

      expect(resumen.totalClientes, 18);
      expect(resumen.clientesActivos, 16);
      expect(resumen.totalAdmins, 2);
      expect(resumen.saldoGlobalCuentas, 125400.50);
      expect(resumen.transaccionesExitosas, 80);
      expect(resumen.catalogoDisponible, isTrue);
    });

    test('UsuarioModel.fromJson handles locked state and creation array date', () {
      final user = UsuarioModel.fromJson({
        'id': 7,
        'clienteId': null,
        'correo': 'admin@gestopago.com',
        'rol': 'ADMIN',
        'activo': true,
        'bloqueado': true,
        'fechaCreacion': [2026, 11, 30, 9, 5],
      });

      expect(user.id, 7);
      expect(user.rol, 'ADMIN');
      expect(user.bloqueado, isTrue);
      expect(user.fechaCreacion, '2026-11-30T09:05:00');
    });

    test('GpFormatters.accountTypeLabel hides raw enum names', () {
      expect(GpFormatters.accountTypeLabel('ADMIN'), 'Cuenta administrativa');
      expect(GpFormatters.accountTypeLabel('CLIENTE'), 'Cuenta personal');
      expect(GpFormatters.accountTypeLabel(null), 'Cuenta personal');
    });
  });
}

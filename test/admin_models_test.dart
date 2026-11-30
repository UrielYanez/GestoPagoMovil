import 'package:flutter_test/flutter_test.dart';
import 'package:gesto_pago_movil/shared/models/api_models.dart';
import 'package:gesto_pago_movil/shared/utils/formatters.dart';

void main() {
  group('Admin models & role formatting', () {
    test('AdminResumenModel.fromJson parses global KPIs', () {
      final resumen = AdminResumenModel.fromJson({
        'totalClientes': 18,
        'clientesActivos': 16,
        'clientesInactivos': 2,
        'totalUsuarios': 20,
        'usuariosActivos': 18,
        'usuariosBloqueados': 1,
        'sesionesActivas': 4,
        'totalAdmins': 2,
        'totalCuentas': 24,
        'cuentasActivas': 21,
        'cuentasBloqueadas': 2,
        'cuentasInactivas': 1,
        'saldoGlobalCuentas': 125400.50,
        'totalTransacciones': 92,
        'transaccionesExitosas': 80,
        'transaccionesRechazadas': 10,
        'transaccionesPendientes': 2,
        'montoTotalTransaccionesExitosas': 45200.00,
        'totalDepositos': 30,
        'montoTotalDepositos': 170000.00,
        'totalProductos': 410,
        'productosActivos': 395,
        'productosInactivos': 15,
        'catalogoDisponible': true,
      });

      expect(resumen.totalClientes, 18);
      expect(resumen.clientesInactivos, 2);
      expect(resumen.sesionesActivas, 4);
      expect(resumen.cuentasActivas, 21);
      expect(resumen.saldoGlobalCuentas, 125400.50);
      expect(resumen.montoTotalTransaccionesExitosas, 45200.00);
      expect(resumen.montoTotalDepositos, 170000.00);
      expect(resumen.productosActivos, 395);
      expect(resumen.catalogoDisponible, isTrue);
    });

    test('UsuarioModel.fromJson handles locked, 2FA and live session fields', () {
      final user = UsuarioModel.fromJson({
        'id': 7,
        'clienteId': null,
        'correo': 'admin@gestopago.com',
        'rol': 'ADMIN',
        'activo': true,
        'bloqueado': true,
        'totpHabilitado': false,
        'sesionActiva': true,
        'plataformaActiva': 'WEB',
        'intentosFallidosAuth': 3,
        'fechaCreacion': [2026, 11, 30, 9, 5],
      });

      expect(user.id, 7);
      expect(user.rol, 'ADMIN');
      expect(user.bloqueado, isTrue);
      expect(user.totpHabilitado, isFalse);
      expect(user.sesionActiva, isTrue);
      expect(user.plataformaActiva, 'WEB');
      expect(user.intentosFallidosAuth, 3);
      expect(user.fechaCreacion, '2026-11-30T09:05:00');
    });

    test('GpFormatters.accountTypeLabel hides raw enum names', () {
      expect(GpFormatters.accountTypeLabel('ADMIN'), 'Cuenta administrativa');
      expect(GpFormatters.accountTypeLabel('CLIENTE'), 'Cuenta personal');
      expect(GpFormatters.accountTypeLabel(null), 'Cuenta personal');
    });
  });
}

import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gesto_pago_movil/core/network/api_error.dart';

void main() {
  group('extractApiError', () {
    test('parsea respuesta 409 SESION_ACTIVA_EXISTENTE aunque data venga como String JSON', () {
      final rawJson = jsonEncode({
        'exito': false,
        'mensaje': 'Ya existe una sesión activa en WEB.',
        'datos': {
          'codigoError': 'SESION_ACTIVA_EXISTENTE',
          'sesionActivaDetectada': true,
          'plataformaActiva': 'WEB',
          'fechaInicioSesion': '2026-11-30T18:45:00',
        },
        'codigoEstado': 409,
      });

      final dioError = DioException(
        requestOptions: RequestOptions(path: '/auth/verificar-2fa'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/auth/verificar-2fa'),
          statusCode: 409,
          data: rawJson,
        ),
      );

      final info = extractApiError(dioError);
      expect(info.status, 409);
      expect(info.message, 'Ya existe una sesión activa en WEB.');
      expect(info.detalles?['codigoError'], 'SESION_ACTIVA_EXISTENTE');
      expect(info.detalles?['plataformaActiva'], 'WEB');
      expect(info.detalles?['fechaInicioSesion'], '2026-11-30T18:45:00');
    });

    test('parsea respuesta 401 con String JSON sin caer en error de conexión', () {
      final dioError = DioException(
        requestOptions: RequestOptions(path: '/auth/sesion'),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: '/auth/sesion'),
          statusCode: 401,
          data: '{"exito":false,"mensaje":"Tu sesión fue cerrada desde WEB.","codigoEstado":401}',
        ),
      );

      final info = extractApiError(dioError);
      expect(info.status, 401);
      expect(info.message, 'Tu sesión fue cerrada desde WEB.');
    });
  });
}

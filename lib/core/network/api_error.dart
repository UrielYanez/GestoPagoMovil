import 'dart:convert';
import 'package:dio/dio.dart';

class ApiErrorInfo implements Exception {
  final int status;
  final String message;
  final Map<String, String>? fieldErrors;
  final Map<String, dynamic>? detalles;

  const ApiErrorInfo({
    required this.status,
    required this.message,
    this.fieldErrors,
    this.detalles,
  });

  @override
  String toString() => message;
}

ApiErrorInfo extractApiError(Object error) {
  if (error is ApiErrorInfo) {
    return error;
  }
  if (error is DioException) {
    final status = error.response?.statusCode ?? 0;
    dynamic data = error.response?.data;

    if (data is String && data.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) {
          data = decoded;
        }
      } catch (_) {}
    }

    if (data is Map) {
      final msg = data['mensaje']?.toString().trim().isNotEmpty == true
          ? data['mensaje'].toString()
          : 'Error al procesar la solicitud.';
      final rawDatos = data['datos'];
      Map<String, String>? fieldErrors;
      Map<String, dynamic>? detalles;

      if (rawDatos is Map) {
        detalles = rawDatos.map((k, v) => MapEntry(k.toString(), v));
        if (status == 400) {
          fieldErrors = {};
          rawDatos.forEach((k, v) {
            if (v is String) {
              fieldErrors![k.toString()] = v;
            }
          });
          if (fieldErrors.isEmpty) fieldErrors = null;
        }
      }

      return ApiErrorInfo(
        status: status,
        message: msg,
        fieldErrors: fieldErrors,
        detalles: detalles,
      );
    }

    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        status == 504) {
      return const ApiErrorInfo(
        status: 504,
        message: 'La solicitud tardó demasiado en responder. Intenta nuevamente.',
      );
    }

    if (error.response == null) {
      return const ApiErrorInfo(
        status: 0,
        message:
            'No fue posible establecer conexión en este momento. Intenta nuevamente en unos segundos.',
      );
    }

    return ApiErrorInfo(
      status: status,
      message: 'Ocurrió un error inesperado al procesar la operación.',
    );
  }

  return const ApiErrorInfo(
    status: 0,
    message: 'Ocurrió un error inesperado.',
  );
}

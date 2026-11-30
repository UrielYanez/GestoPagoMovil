import 'package:dio/dio.dart';
import '../config/env_config.dart';
import '../validation/validators.dart';

typedef UnauthorizedCallback = void Function(String message);

class ApiClient {
  final Dio _dio;
  String? _token;
  bool _hasAuthenticatedSession = false;
  UnauthorizedCallback? onUnauthorized;

  ApiClient({String? baseUrl})
      : _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ?? EnvConfig.apiBaseUrl,
            connectTimeout: EnvConfig.connectTimeout,
            receiveTimeout: EnvConfig.receiveTimeout,
            sendTimeout: EnvConfig.sendTimeout,
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              'X-Client-Platform': 'MOVIL',
            },
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers['X-Client-Platform'] = 'MOVIL';
          if (_token != null && _token!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_token';
          } else {
            options.headers.remove('Authorization');
          }
          if (options.data is Map || options.data is List) {
            options.data = GpValidators.sanitizePayload(options.data);
          }
          handler.next(options);
        },
        onError: (error, handler) {
          final status = error.response?.statusCode;
          final url = error.requestOptions.path;
          final isAuthCheckOrPublic = url.contains('/auth/login') ||
              url.contains('/auth/verificar-2fa') ||
              url.contains('/auth/recuperar-2fa') ||
              url.contains('/auth/restablecer-password') ||
              url.contains('/auth/sesion');

          if (status == 401 &&
              !isAuthCheckOrPublic &&
              _hasAuthenticatedSession) {
            final data = error.response?.data;
            final msg = (data is Map && data['mensaje'] != null)
                ? data['mensaje'].toString()
                : 'Tu sesión expiró o fue cerrada en otro dispositivo.';
            _hasAuthenticatedSession = false;
            _token = null;
            onUnauthorized?.call(msg);
          }
          handler.next(error);
        },
      ),
    );
  }

  void setSessionToken(String? token, {bool active = false}) {
    _token = token;
    _hasAuthenticatedSession = active && token != null && token.isNotEmpty;
  }

  void clearSessionToken() {
    _token = null;
    _hasAuthenticatedSession = false;
  }

  Future<Response<dynamic>> post(String path, {dynamic data}) =>
      _dio.post(path, data: data);

  Future<Response<dynamic>> patch(String path, {dynamic data}) =>
      _dio.patch(path, data: data);

  Future<Response<dynamic>> get(String path) => _dio.get(path);
}

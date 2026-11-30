import '../../../core/network/api_client.dart';
import '../../../shared/models/api_models.dart';

class AuthApi {
  final ApiClient _client;
  AuthApi(this._client);

  Future<LoginResponseModel> login({
    required String correo,
    required String password,
  }) async {
    final res = await _client.post(
      '/auth/login',
      data: {
        'correo': correo,
        'password': password,
        'plataforma': 'MOVIL',
      },
    );
    final api = ApiResponse<LoginResponseModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => LoginResponseModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<LoginResponseModel> verify2fa({
    required String challengeToken,
    required String codigo2fa,
    required bool forzarCierreSesion,
    bool solicitarRevincularQr = false,
  }) async {
    final res = await _client.post(
      '/auth/verificar-2fa',
      data: {
        'challengeToken': challengeToken,
        'codigo2fa': codigo2fa,
        'forzarCierreSesion': forzarCierreSesion,
        'solicitarRevincularQr': solicitarRevincularQr,
      },
    );
    final api = ApiResponse<LoginResponseModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => LoginResponseModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<LoginResponseModel> recover2fa({
    required String challengeToken,
    required bool mostrarQr,
  }) async {
    final res = await _client.post(
      '/auth/recuperar-2fa',
      data: {
        'challengeToken': challengeToken,
        'mostrarQr': mostrarQr,
      },
    );
    final api = ApiResponse<LoginResponseModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => LoginResponseModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<LoginResponseModel> iniciarVinculacion2fa(String password) async {
    final res = await _client.post(
      '/auth/2fa/iniciar-vinculacion',
      data: {'password': password},
    );
    final api = ApiResponse<LoginResponseModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => LoginResponseModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<LoginResponseModel> confirmarVinculacion2fa(String codigo2fa) async {
    final res = await _client.post(
      '/auth/2fa/confirmar-vinculacion',
      data: {'codigo2fa': codigo2fa},
    );
    final api = ApiResponse<LoginResponseModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => LoginResponseModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<String> requestPasswordRecovery(String correo) async {
    final res = await _client.post(
      '/auth/solicitar-recuperacion-password',
      data: {'correo': correo},
    );
    final map = Map<String, dynamic>.from(res.data as Map);
    return map['mensaje']?.toString() ?? 'Solicitud procesada.';
  }

  Future<String> resetPassword({
    required String correo,
    required String codigo,
    required String nuevaPassword,
  }) async {
    final res = await _client.post(
      '/auth/restablecer-password',
      data: {
        'correo': correo,
        'codigo': codigo,
        'nuevaPassword': nuevaPassword,
      },
    );
    final map = Map<String, dynamic>.from(res.data as Map);
    return map['mensaje']?.toString() ?? 'Contraseña actualizada.';
  }

  Future<ClienteModel> registerClient(Map<String, dynamic> payload) async {
    final res = await _client.post('/clientes', data: payload);
    final api = ApiResponse<ClienteModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => ClienteModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<String> reactivateAccount({
    required String correo,
    required String password,
    required String curp,
    required String rfc,
    required String fechaNacimiento,
  }) async {
    final res = await _client.post(
      '/clientes/reactivar',
      data: {
        'correo': correo,
        'password': password,
        'curp': curp,
        'rfc': rfc,
        'fechaNacimiento': fechaNacimiento,
      },
    );
    final map = Map<String, dynamic>.from(res.data as Map);
    return map['mensaje']?.toString() ?? 'Cuenta reactivada exitosamente.';
  }

  Future<LoginResponseModel> getSessionState() async {
    final res = await _client.post('/auth/sesion');
    final api = ApiResponse<LoginResponseModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => LoginResponseModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<void> logout() async {
    await _client.post('/auth/logout');
  }
}

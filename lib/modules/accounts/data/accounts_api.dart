import '../../../core/network/api_client.dart';
import '../../../shared/models/api_models.dart';

class AccountsApi {
  final ApiClient _client;
  AccountsApi(this._client);

  Future<List<CuentaModel>> getMyAccounts() async {
    final res = await _client.post('/cuentas/mis-cuentas');
    final api = ApiResponse<List<CuentaModel>>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => (raw as List? ?? [])
          .whereType<Map>()
          .map((e) => CuentaModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
    return api.datos ?? [];
  }

  Future<CuentaModel> createAccount({int? clienteId}) async {
    final res = await _client.post(
      '/cuentas',
      data: clienteId != null ? {'clienteId': clienteId} : <String, dynamic>{},
    );
    final api = ApiResponse<CuentaModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => CuentaModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<CuentaModel> deposit({
    required String numeroCuenta,
    required double monto,
    String? concepto,
  }) async {
    final res = await _client.post(
      '/cuentas/depositar',
      data: {
        'numeroCuenta': numeroCuenta,
        'monto': monto,
        if (concepto != null && concepto.trim().isNotEmpty)
          'concepto': concepto.trim(),
      },
    );
    final api = ApiResponse<CuentaModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => CuentaModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<HistorialDepositosResponseModel> getDepositHistory(
      Map<String, dynamic> payload) async {
    final res = await _client.post('/cuentas/depositos/historial', data: payload);
    final api = ApiResponse<HistorialDepositosResponseModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => HistorialDepositosResponseModel.fromJson(
          Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }
}

import '../../../core/network/api_client.dart';
import '../../../shared/models/api_models.dart';

class PaymentsApi {
  final ApiClient _client;
  PaymentsApi(this._client);

  Future<ResultadoCarritoPagoModel> processCart({
    required String numeroCuenta,
    required String pin,
    required List<Map<String, dynamic>> items,
  }) async {
    final res = await _client.post(
      '/pagos/procesar-lote',
      data: {
        'numeroCuenta': numeroCuenta,
        'pin': pin,
        'items': items,
      },
    );
    final api = ApiResponse<ResultadoCarritoPagoModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => ResultadoCarritoPagoModel.fromJson(
          Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<ComprobantePagoModel> conciliate({
    String? upc,
    String? idOperacionCliente,
  }) async {
    final res = await _client.post(
      '/pagos/conciliar',
      data: {
        'upc': ?upc,
        'idOperacionCliente': ?idOperacionCliente,
      },
    );
    final api = ApiResponse<ComprobantePagoModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) =>
          ComprobantePagoModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }
}

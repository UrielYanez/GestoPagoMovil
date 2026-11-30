import '../../../core/network/api_client.dart';
import '../../../shared/models/api_models.dart';

class HistoryApi {
  final ApiClient _client;
  HistoryApi(this._client);

  Future<PaginatedResponse<ComprobantePagoModel>> getHistory({
    String? numeroCuenta,
    String? estado,
    int page = 0,
    int size = 10,
  }) async {
    final res = await _client.post(
      '/pagos/historial',
      data: {
        if (numeroCuenta != null && numeroCuenta.isNotEmpty)
          'numeroCuenta': numeroCuenta,
        if (estado != null && estado.isNotEmpty) 'estado': estado,
        'page': page,
        'size': size,
      },
    );
    final api = ApiResponse<PaginatedResponse<ComprobantePagoModel>>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => PaginatedResponse.fromJson(
        Map<String, dynamic>.from(raw as Map),
        ComprobantePagoModel.fromJson,
      ),
    );
    return api.datos ??
        const PaginatedResponse(
          contenido: [],
          paginaActual: 0,
          tamanoPagina: 10,
          totalElementos: 0,
          totalPaginas: 0,
          esPrimera: true,
          esUltima: true,
        );
  }

  Future<ComprobantePagoModel> conciliate({String? upc}) async {
    final res = await _client.post('/pagos/conciliar', data: {'upc': upc});
    final api = ApiResponse<ComprobantePagoModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) =>
          ComprobantePagoModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }
}

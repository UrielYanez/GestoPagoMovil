import '../../../core/network/api_client.dart';
import '../../../shared/models/api_models.dart';

class CatalogApi {
  final ApiClient _client;
  CatalogApi(this._client);

  Future<CatalogoFiltrosModel> getFilters([Map<String, dynamic>? params]) async {
    final res = await _client.post(
      '/productos/filtros',
      data: params ?? <String, dynamic>{},
    );
    final api = ApiResponse<CatalogoFiltrosModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) =>
          CatalogoFiltrosModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }

  Future<PaginatedResponse<CatProductModel>> searchProducts(
      Map<String, dynamic> params) async {
    final res = await _client.post('/productos/buscar', data: params);
    final api = ApiResponse<PaginatedResponse<CatProductModel>>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => PaginatedResponse.fromJson(
        Map<String, dynamic>.from(raw as Map),
        CatProductModel.fromJson,
      ),
    );
    return api.datos ??
        const PaginatedResponse(
          contenido: [],
          paginaActual: 0,
          tamanoPagina: 20,
          totalElementos: 0,
          totalPaginas: 0,
          esPrimera: true,
          esUltima: true,
        );
  }

  Future<CatProductModel> getProductDetail(String idProducto) async {
    final res = await _client.post(
      '/productos/detalle',
      data: {'idProducto': idProducto},
    );
    final api = ApiResponse<CatProductModel>.fromJson(
      Map<String, dynamic>.from(res.data as Map),
      (raw) => CatProductModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    if (api.datos == null) throw Exception(api.mensaje);
    return api.datos!;
  }
}

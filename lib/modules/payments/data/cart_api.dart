import '../../../core/network/api_client.dart';
import '../../../shared/models/api_models.dart';

class CartApi {
  final ApiClient _client;
  CartApi(this._client);

  Future<CarritoResponseModel> getMyCart() async {
    final res = await _client.post('/carrito/mi-carrito');
    return _parse(res.data);
  }

  Future<CarritoResponseModel> addItem(
    String idProducto, {
    int cantidad = 1,
  }) async {
    final res = await _client.post(
      '/carrito/agregar',
      data: {'idProducto': idProducto, 'cantidad': cantidad},
    );
    return _parse(res.data);
  }

  Future<CarritoResponseModel> updateItem({
    required String idProducto,
    int? cantidad,
    bool? seleccionado,
    String? montoVariable,
  }) async {
    final res = await _client.patch(
      '/carrito/actualizar',
      data: {
        'idProducto': idProducto,
        'cantidad': ?cantidad,
        'seleccionado': ?seleccionado,
        'montoVariable': ?montoVariable,
      },
    );
    return _parse(res.data);
  }

  Future<CarritoResponseModel> selectAll(bool seleccionado) async {
    final res = await _client.patch(
      '/carrito/seleccionar-todos',
      data: {'seleccionado': seleccionado},
    );
    return _parse(res.data);
  }

  Future<CarritoResponseModel> removeItems(List<String> idProductos) async {
    final res = await _client.post(
      '/carrito/eliminar',
      data: {'idProductos': idProductos},
    );
    return _parse(res.data);
  }

  Future<CarritoResponseModel> clearCart() async {
    final res = await _client.post('/carrito/vaciar');
    return _parse(res.data);
  }

  CarritoResponseModel _parse(dynamic rawData) {
    final api = ApiResponse<CarritoResponseModel>.fromJson(
      Map<String, dynamic>.from(rawData as Map),
      (raw) =>
          CarritoResponseModel.fromJson(Map<String, dynamic>.from(raw as Map)),
    );
    return api.datos ??
        const CarritoResponseModel(
          items: [],
          totalItemsCount: 0,
          totalUnitsCount: 0,
          selectedUnitsCount: 0,
          selectedTotal: 0,
        );
  }
}

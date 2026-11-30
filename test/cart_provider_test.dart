import 'package:flutter_test/flutter_test.dart';
import 'package:gesto_pago_movil/core/cart/cart_provider.dart';
import 'package:gesto_pago_movil/core/network/api_client.dart';
import 'package:gesto_pago_movil/modules/payments/data/cart_api.dart';
import 'package:gesto_pago_movil/shared/models/api_models.dart';

class _FakeCartApi extends CartApi {
  int clearCalls = 0;
  final List<Map<String, dynamic>> updates = [];
  CarritoResponseModel serverState = const CarritoResponseModel(
    items: [],
    totalItemsCount: 0,
    totalUnitsCount: 0,
    selectedUnitsCount: 0,
    selectedTotal: 0,
  );

  _FakeCartApi() : super(ApiClient(baseUrl: 'http://localhost:8081'));

  @override
  Future<CarritoResponseModel> getMyCart() async => serverState;

  @override
  Future<CarritoResponseModel> addItem(String idProducto,
      {int cantidad = 1}) async {
    return serverState;
  }

  @override
  Future<CarritoResponseModel> updateItem({
    required String idProducto,
    int? cantidad,
    bool? seleccionado,
    String? montoVariable,
  }) async {
    updates.add({
      'idProducto': idProducto,
      'cantidad': cantidad,
      'seleccionado': seleccionado,
    });
    return serverState;
  }

  @override
  Future<CarritoResponseModel> clearCart() async {
    clearCalls++;
    return serverState;
  }
}

void main() {
  const recargaTelcel = CatProductModel(
    idProducto: '406',
    idServicio: '133',
    servicio: 'Telcel',
    producto: 'Amigo \$100',
    precio: 100,
    idCatTipoServicio: '2',
    nombreCategoria: 'Recargas Telcel',
    tipoFront: '1',
    tipoOperacionSugerido: 'RECARGA',
  );

  const giftXbox = CatProductModel(
    idProducto: '501',
    idServicio: '201',
    servicio: 'Xbox',
    producto: 'Xbox \$300',
    precio: 300,
    idCatTipoServicio: '11',
    nombreCategoria: 'Entretenimiento y Gift Cards',
    tipoFront: '1',
    tipoOperacionSugerido: 'GIFTCARD',
  );

  test('CartProvider sincroniza con backend, aplica regla híbrida Opción A y conserva BD al cerrar sesión',
      () async {
    final api = _FakeCartApi();
    api.serverState = const CarritoResponseModel(
      items: [
        CarritoItemResponseModel(
          product: recargaTelcel,
          quantity: 1,
          selected: true,
        ),
        CarritoItemResponseModel(
          product: giftXbox,
          quantity: 1,
          selected: true,
        ),
      ],
      totalItemsCount: 2,
      totalUnitsCount: 2,
      selectedUnitsCount: 2,
      selectedTotal: 400,
    );

    final cart = CartProvider(cartApi: api);
    cart.syncAuthState(true);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(cart.totalItemsCount, 2);
    expect(CartProvider.supportsMultipleQuantity(recargaTelcel), isFalse);
    expect(CartProvider.supportsMultipleQuantity(giftXbox), isTrue);

    // Intentar incrementar recarga NO sube de 1
    cart.incrementItem('406');
    expect(cart.getItemQuantity('406'), 1);

    // Incrementar Gift Card sí sube a 2
    api.serverState = const CarritoResponseModel(
      items: [
        CarritoItemResponseModel(
          product: recargaTelcel,
          quantity: 1,
          selected: true,
        ),
        CarritoItemResponseModel(
          product: giftXbox,
          quantity: 2,
          selected: true,
        ),
      ],
      totalItemsCount: 2,
      totalUnitsCount: 3,
      selectedUnitsCount: 3,
      selectedTotal: 700,
    );
    cart.incrementItem('501');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cart.getItemQuantity('501'), 2);
    expect(cart.selectedTotal, 700);

    // Deseleccionar recarga recalcula total parcial
    api.serverState = const CarritoResponseModel(
      items: [
        CarritoItemResponseModel(
          product: recargaTelcel,
          quantity: 1,
          selected: false,
        ),
        CarritoItemResponseModel(
          product: giftXbox,
          quantity: 2,
          selected: true,
        ),
      ],
      totalItemsCount: 2,
      totalUnitsCount: 3,
      selectedUnitsCount: 2,
      selectedTotal: 600,
    );
    cart.toggleSelect('406');
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(cart.selectedItems.length, 1);
    expect(cart.selectedTotal, 600);

    // Cerrar sesión limpia memoria pero NO llama clearCart() en BD
    cart.syncAuthState(false);
    expect(cart.totalItemsCount, 0);
    expect(api.clearCalls, 0);
  });
}

import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../modules/payments/data/cart_api.dart';
import '../../shared/models/api_models.dart';

class CartItemLocal {
  final CatProductModel product;
  final int quantity;
  final bool selected;
  final String telefono;
  final String referencia;
  final String montoVariable;

  const CartItemLocal({
    required this.product,
    required this.quantity,
    required this.selected,
    this.telefono = '',
    this.referencia = '',
    this.montoVariable = '',
  });

  CartItemLocal copyWith({
    CatProductModel? product,
    int? quantity,
    bool? selected,
    String? telefono,
    String? referencia,
    String? montoVariable,
  }) {
    return CartItemLocal(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
      selected: selected ?? this.selected,
      telefono: telefono ?? this.telefono,
      referencia: referencia ?? this.referencia,
      montoVariable: montoVariable ?? this.montoVariable,
    );
  }
}

class CartProvider extends ChangeNotifier {
  static const int maxQuantityPerProduct = 10;

  final CartApi cartApi;

  List<CartItemLocal> _items = [];
  bool _loadingCart = false;
  bool _authenticated = false;
  int _syncSeq = 0;

  final Map<String, ({String telefono, String referencia})> _localFields = {};
  final Map<String, String> _pendingMonto = {};
  final Map<String, Timer> _montoTimers = {};

  CartProvider({required this.cartApi});

  List<CartItemLocal> get items => List.unmodifiable(_items);
  bool get loadingCart => _loadingCart;
  int get totalItemsCount => _items.length;
  int get totalUnitsCount =>
      _items.fold(0, (sum, i) => sum + i.quantity);
  List<CartItemLocal> get selectedItems =>
      _items.where((i) => i.selected).toList();
  int get selectedUnitsCount =>
      selectedItems.fold(0, (sum, i) => sum + i.quantity);

  double get selectedTotal => selectedItems.fold(
      0.0, (sum, i) => sum + getUnitPrice(i) * i.quantity);

  static bool supportsMultipleQuantity(CatProductModel product) {
    return product.tipoOperacionSugerido == 'GIFTCARD' ||
        product.tipoOperacionSugerido == 'COMPRA_PIN' ||
        product.idCatTipoServicio == '10' ||
        product.idCatTipoServicio == '11';
  }

  static int maxQuantityForProduct(CatProductModel product) {
    return supportsMultipleQuantity(product) ? maxQuantityPerProduct : 1;
  }

  static double getUnitPrice(CartItemLocal item) {
    if (item.product.isVariableAmount) {
      final parsed = double.tryParse(item.montoVariable.replaceAll(',', '').trim()) ?? 0;
      return parsed > 0 ? parsed : 0;
    }
    return item.product.precio ?? 0;
  }

  int getItemQuantity(String idProducto) {
    for (final item in _items) {
      if (item.product.idProducto == idProducto) return item.quantity;
    }
    return 0;
  }

  void syncAuthState(bool authenticated) {
    if (_authenticated == authenticated) return;
    _authenticated = authenticated;
    if (!authenticated) {
      _syncSeq++;
      _cancelAllTimers();
      _localFields.clear();
      _items = [];
      _loadingCart = false;
      notifyListeners();
    } else {
      refreshCart();
    }
  }

  Future<void> refreshCart() async {
    if (!_authenticated) {
      _items = [];
      notifyListeners();
      return;
    }
    final seq = ++_syncSeq;
    _loadingCart = true;
    notifyListeners();
    try {
      final dto = await cartApi.getMyCart();
      if (_authenticated && seq == _syncSeq) {
        _applyServerCart(dto);
      }
    } catch (_) {
    } finally {
      if (seq == _syncSeq) {
        _loadingCart = false;
        notifyListeners();
      }
    }
  }

  void _applyServerCart(CarritoResponseModel dto) {
    final nextLocal = <String, ({String telefono, String referencia})>{};
    _items = dto.items.map((srv) {
      final id = srv.product.idProducto;
      final local = _localFields[id];
      if (local != null) {
        nextLocal[id] = local;
      }
      final maxQty = maxQuantityForProduct(srv.product);
      final pendingMonto = _pendingMonto[id];
      return CartItemLocal(
        product: srv.product,
        quantity: srv.quantity.clamp(1, maxQty),
        selected: srv.selected,
        telefono: local?.telefono ?? '',
        referencia: local?.referencia ?? '',
        montoVariable: pendingMonto ?? srv.montoVariable,
      );
    }).toList();
    _localFields
      ..clear()
      ..addAll(nextLocal);
    notifyListeners();
  }

  void _syncMutation(Future<CarritoResponseModel> Function() req) {
    if (!_authenticated) return;
    final seq = ++_syncSeq;
    req().then((dto) {
      if (_authenticated && seq == _syncSeq) {
        _applyServerCart(dto);
      }
    }).catchError((_) {
      if (_authenticated && seq == _syncSeq) {
        refreshCart();
      }
    });
  }

  void addItem(CatProductModel product) {
    final maxQty = maxQuantityForProduct(product);
    final idx =
        _items.indexWhere((i) => i.product.idProducto == product.idProducto);
    final existing = idx >= 0 ? _items[idx] : null;
    if (existing != null) {
      _items = [
        for (final it in _items)
          if (it.product.idProducto == product.idProducto)
            it.copyWith(
              selected: true,
              quantity: (it.quantity + 1).clamp(1, maxQty),
            )
          else
            it,
      ];
    } else {
      final local = _localFields[product.idProducto];
      _items = [
        ..._items,
        CartItemLocal(
          product: product,
          quantity: 1,
          selected: true,
          telefono: local?.telefono ?? '',
          referencia: local?.referencia ?? '',
        ),
      ];
    }
    notifyListeners();
    if (existing == null || existing.quantity < maxQty || !existing.selected) {
      _syncMutation(() => cartApi.addItem(product.idProducto, cantidad: 1));
    }
  }

  void incrementItem(String idProducto) {
    final idx = _items.indexWhere((i) => i.product.idProducto == idProducto);
    if (idx < 0) return;
    final current = _items[idx];
    final maxQty = maxQuantityForProduct(current.product);
    if (current.quantity >= maxQty) return;
    final nextQty = (current.quantity + 1).clamp(1, maxQty);
    _items = [
      for (final it in _items)
        if (it.product.idProducto == idProducto)
          it.copyWith(quantity: nextQty)
        else
          it,
    ];
    notifyListeners();
    _syncMutation(
        () => cartApi.updateItem(idProducto: idProducto, cantidad: nextQty));
  }

  void decrementItem(String idProducto) {
    final idx = _items.indexWhere((i) => i.product.idProducto == idProducto);
    if (idx < 0) return;
    final nextQty = _items[idx].quantity - 1;
    if (nextQty <= 0) {
      removeItem(idProducto);
      return;
    }
    _items = [
      for (final it in _items)
        if (it.product.idProducto == idProducto)
          it.copyWith(quantity: nextQty)
        else
          it,
    ];
    notifyListeners();
    _syncMutation(
        () => cartApi.updateItem(idProducto: idProducto, cantidad: nextQty));
  }

  void removeItem(String idProducto) {
    _localFields.remove(idProducto);
    _montoTimers.remove(idProducto)?.cancel();
    _pendingMonto.remove(idProducto);
    _items = _items.where((i) => i.product.idProducto != idProducto).toList();
    notifyListeners();
    _syncMutation(() => cartApi.removeItems([idProducto]));
  }

  void toggleSelect(String idProducto) {
    final idx = _items.indexWhere((i) => i.product.idProducto == idProducto);
    if (idx < 0) return;
    final nextSel = !_items[idx].selected;
    _items = [
      for (final it in _items)
        if (it.product.idProducto == idProducto)
          it.copyWith(selected: nextSel)
        else
          it,
    ];
    notifyListeners();
    _syncMutation(
        () => cartApi.updateItem(idProducto: idProducto, seleccionado: nextSel));
  }

  void toggleSelectAll(bool selected) {
    _items = _items.map((i) => i.copyWith(selected: selected)).toList();
    notifyListeners();
    _syncMutation(() => cartApi.selectAll(selected));
  }

  void updateItemFields(
    String idProducto, {
    String? telefono,
    String? referencia,
    String? montoVariable,
  }) {
    if (telefono != null || referencia != null) {
      final prev = _localFields[idProducto] ?? (telefono: '', referencia: '');
      _localFields[idProducto] = (
        telefono: telefono ?? prev.telefono,
        referencia: referencia ?? prev.referencia,
      );
    }

    _items = [
      for (final it in _items)
        if (it.product.idProducto == idProducto)
          it.copyWith(
            telefono: telefono,
            referencia: referencia,
            montoVariable: montoVariable,
          )
        else
          it,
    ];
    notifyListeners();

    if (montoVariable != null) {
      _pendingMonto[idProducto] = montoVariable;
      _montoTimers[idProducto]?.cancel();
      _montoTimers[idProducto] = Timer(
        const Duration(milliseconds: 400),
        () {
          _montoTimers.remove(idProducto);
          _pendingMonto.remove(idProducto);
          _syncMutation(() => cartApi.updateItem(
                idProducto: idProducto,
                montoVariable: montoVariable,
              ));
        },
      );
    }
  }

  void clearCart() {
    _cancelAllTimers();
    _localFields.clear();
    _items = [];
    notifyListeners();
    _syncMutation(() => cartApi.clearCart());
  }

  void _cancelAllTimers() {
    for (final t in _montoTimers.values) {
      t.cancel();
    }
    _montoTimers.clear();
    _pendingMonto.clear();
  }

  @override
  void dispose() {
    _cancelAllTimers();
    super.dispose();
  }
}

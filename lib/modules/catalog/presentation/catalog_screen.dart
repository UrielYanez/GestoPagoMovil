import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/cart/cart_provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../shared/models/api_models.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gp_badge.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_empty_state.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_service_logo.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../data/catalog_api.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _searchCtrl = TextEditingController();
  final _minPriceCtrl = TextEditingController();
  final _maxPriceCtrl = TextEditingController();

  String _tipoOperacion = 'TODOS';
  String _categoria = '';
  String _proveedor = '';
  String _ordenarPor = 'NOMBRE_ASC';
  bool _soloMontoAbierto = false;
  int _page = 0;

  bool _loading = true;
  CatalogoFiltrosModel? _facets;
  List<CatProductModel> _products = [];
  int _totalElements = 0;
  int _totalPages = 0;

  @override
  void initState() {
    super.initState();
    _loadAll(0);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll(int page) async {
    final rangeErr = GpValidators.validatePriceRange(
      _minPriceCtrl.text,
      _maxPriceCtrl.text,
    );
    if (rangeErr != null) {
      GpToast.warning(context, 'Rango de precios inválido', detail: rangeErr);
      return;
    }

    setState(() => _loading = true);
    try {
      final catalogApi = context.read<CatalogApi>();
      final facetParams = GpValidators.stripEmptyOptionals({
        'busqueda': _searchCtrl.text,
        'tipoOperacion': _tipoOperacion == 'TODOS' ? null : _tipoOperacion,
        'idCatTipoServicio': _categoria,
        'idServicio': _proveedor,
        'soloMontoAbierto': _soloMontoAbierto ? true : null,
      });

      final facets = await catalogApi.getFilters(facetParams);

      var validCat = _categoria;
      if (validCat.isNotEmpty &&
          !facets.categorias.any((c) => c.id == validCat)) {
        validCat = '';
      }
      var validProv = _proveedor;
      if (validProv.isNotEmpty &&
          !facets.proveedores.any((p) => p.id == validProv)) {
        validProv = '';
      }

      final searchParams = GpValidators.stripEmptyOptionals({
        'busqueda': _searchCtrl.text,
        'tipoOperacion': _tipoOperacion == 'TODOS' ? null : _tipoOperacion,
        'idCatTipoServicio': validCat,
        'idServicio': validProv,
        'precioMin': GpValidators.parseFormattedNumber(_minPriceCtrl.text),
        'precioMax': GpValidators.parseFormattedNumber(_maxPriceCtrl.text),
        'soloMontoAbierto': _soloMontoAbierto ? true : null,
        'ordenarPor': _ordenarPor,
        'page': page,
        'size': 15,
      });

      final res = await catalogApi.searchProducts(searchParams);
      if (!mounted) return;
      setState(() {
        _facets = facets;
        _categoria = validCat;
        _proveedor = validProv;
        _products = res.contenido;
        _totalElements = res.totalElementos;
        _totalPages = res.totalPaginas;
        _page = res.paginaActual;
      });
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'Error al cargar catálogo',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openFilterSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final cats = _facets?.categorias ?? [];
          final provs = _facets?.proveedores ?? [];
          return Padding(
            padding: EdgeInsets.fromLTRB(
                18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Filtros en cascada',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: ctx.gpForeground,
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: cats.any((c) => c.id == _categoria)
                        ? _categoria
                        : '',
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    items: [
                      const DropdownMenuItem(
                          value: '', child: Text('Todas las categorías')),
                      ...cats.map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text('${c.nombre} (${c.total})',
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) async {
                      setState(() {
                        _categoria = v ?? '';
                        _proveedor = '';
                      });
                      Navigator.of(ctx).pop();
                      await _loadAll(0);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: provs.any((p) => p.id == _proveedor)
                        ? _proveedor
                        : '',
                    isExpanded: true,
                    decoration: const InputDecoration(
                        labelText: 'Proveedor / Compañía'),
                    items: [
                      const DropdownMenuItem(
                          value: '', child: Text('Todos los proveedores')),
                      ...provs.map((p) => DropdownMenuItem(
                            value: p.id,
                            child: Text('${p.nombre} (${p.total})',
                                overflow: TextOverflow.ellipsis),
                          )),
                    ],
                    onChanged: (v) {
                      setSheet(() => _proveedor = v ?? '');
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _ordenarPor,
                    decoration: const InputDecoration(labelText: 'Ordenar por'),
                    items: const [
                      DropdownMenuItem(
                          value: 'NOMBRE_ASC', child: Text('Nombre (A-Z)')),
                      DropdownMenuItem(
                          value: 'PRECIO_ASC', child: Text('Menor precio')),
                      DropdownMenuItem(
                          value: 'PRECIO_DESC', child: Text('Mayor precio')),
                      DropdownMenuItem(
                          value: 'PROVEEDOR_ASC', child: Text('Proveedor')),
                    ],
                    onChanged: (v) =>
                        setSheet(() => _ordenarPor = v ?? 'NOMBRE_ASC'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _minPriceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Precio mín.',
                            hintText: _facets != null
                                ? _facets!.precioMinimo.toStringAsFixed(0)
                                : '0',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _maxPriceCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Precio máx.',
                            hintText: _facets != null
                                ? _facets!.precioMaximo.toStringAsFixed(0)
                                : '5000',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Solo monto abierto / recibo variable',
                        style: TextStyle(fontSize: 13)),
                    value: _soloMontoAbierto,
                    onChanged: (v) => setSheet(() => _soloMontoAbierto = v),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: GpButton(
                          label: 'Limpiar',
                          variant: GpButtonVariant.outline,
                          compact: true,
                          onPressed: () {
                            setState(() {
                              _tipoOperacion = 'TODOS';
                              _categoria = '';
                              _proveedor = '';
                              _ordenarPor = 'NOMBRE_ASC';
                              _soloMontoAbierto = false;
                              _searchCtrl.clear();
                              _minPriceCtrl.clear();
                              _maxPriceCtrl.clear();
                            });
                            Navigator.of(ctx).pop();
                            _loadAll(0);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GpButton(
                          label: 'Aplicar',
                          compact: true,
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _loadAll(0);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showProductDetail(CatProductModel p) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GpServiceLogo(url: p.imagenUrl, alt: p.servicio, size: 48),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p.servicio.toUpperCase(),
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: ctx.gpMuted)),
                      Text(p.producto,
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: ctx.gpForeground)),
                    ],
                  ),
                ),
                GpStatusBadge(status: p.tipoOperacionSugerido),
              ],
            ),
            const SizedBox(height: 14),
            Text('Categoría: ${p.nombreCategoria}',
                style: TextStyle(fontSize: 13, color: ctx.gpMuted)),
            if (p.etiquetaReferencia != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Requisito: ${p.etiquetaReferencia}',
                    style: TextStyle(fontSize: 13, color: ctx.gpMuted)),
              ),
            if (p.legend != null && p.legend!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(p.legend!,
                    style: TextStyle(fontSize: 12.5, color: ctx.gpForeground)),
              ),
            const SizedBox(height: 16),
            GpButton(
              label: 'Agregar al carrito',
              icon: LucideIcons.shoppingCart,
              fullWidth: true,
              onPressed: () {
                context.read<CartProvider>().addItem(p);
                Navigator.of(ctx).pop();
                GpToast.success(context, 'Agregado al carrito',
                    detail: p.producto);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return RefreshIndicator(
      onRefresh: () => _loadAll(_page),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catálogo de productos',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: context.gpForeground,
                      ),
                    ),
                    Text(
                      '$_totalElements producto(s) disponibles',
                      style: TextStyle(fontSize: 12.5, color: context.gpMuted),
                    ),
                  ],
                ),
              ),
              IconButton.outlined(
                icon: const Icon(LucideIcons.slidersHorizontal, size: 18),
                onPressed: _openFilterSheet,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _searchCtrl,
            onSubmitted: (_) => _loadAll(0),
            decoration: InputDecoration(
              hintText: 'Buscar Telcel, Netflix, CFE...',
              prefixIcon: const Icon(LucideIcons.search, size: 18),
              suffixIcon: IconButton(
                icon: const Icon(LucideIcons.arrowRight, size: 18),
                onPressed: () => _loadAll(0),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _tabChip('TODOS', 'Todos'),
                _tabChip('RECARGA', 'Recargas'),
                _tabChip('GIFTCARD', 'Gift Cards'),
                _tabChip('PAGO_SERVICIO', 'Servicios'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: GpLoadingView(message: 'Cargando catálogo...'),
            )
          else if (_products.isEmpty)
            const GpEmptyState(
              icon: LucideIcons.packageSearch,
              title: 'Sin resultados',
              description: 'Prueba ajustando los filtros o la búsqueda.',
            )
          else
            ..._products.map((p) {
              final qty = cart.getItemQuantity(p.idProducto);
              final allowMulti = CartProvider.supportsMultipleQuantity(p);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GpCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          GpServiceLogo(url: p.imagenUrl, alt: p.servicio),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.servicio.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: context.gpMuted,
                                  ),
                                ),
                                Text(
                                  p.producto,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: context.gpForeground,
                                  ),
                                ),
                                Text(
                                  p.nombreCategoria,
                                  style: TextStyle(
                                      fontSize: 11.5, color: context.gpMuted),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          GpStatusBadge(status: p.tipoOperacionSugerido),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            p.isVariableAmount
                                ? 'Monto variable'
                                : GpFormatters.currency(p.precio),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: context.isDark
                                  ? GpColors.accent
                                  : context.gpForeground,
                            ),
                          ),
                          if (qty > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: GpColors.accent.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                allowMulti ? 'En carrito (x$qty)' : 'En carrito',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: GpColors.accentForeground,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (qty > 0)
                        Row(
                          children: [
                            IconButton.outlined(
                              icon: const Icon(LucideIcons.info, size: 17),
                              onPressed: () => _showProductDetail(p),
                            ),
                            const SizedBox(width: 6),
                            if (allowMulti)
                              Container(
                                decoration: BoxDecoration(
                                  color: context.gpSurfaceSecondary,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: context.gpBorder),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(LucideIcons.minus,
                                          size: 16),
                                      onPressed: () =>
                                          cart.decrementItem(p.idProducto),
                                    ),
                                    Text(
                                      '$qty',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                    IconButton(
                                      icon:
                                          const Icon(LucideIcons.plus, size: 16),
                                      onPressed: qty >= 10
                                          ? null
                                          : () =>
                                              cart.incrementItem(p.idProducto),
                                    ),
                                  ],
                                ),
                              )
                            else
                              IconButton.outlined(
                                icon: const Icon(LucideIcons.trash2,
                                    size: 17, color: GpColors.danger),
                                onPressed: () => cart.removeItem(p.idProducto),
                              ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GpButton(
                                label: 'Ver carrito',
                                compact: true,
                                icon: LucideIcons.shoppingCart,
                                onPressed: () => context.go('/pagar'),
                              ),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            IconButton.outlined(
                              icon: const Icon(LucideIcons.info, size: 17),
                              onPressed: () => _showProductDetail(p),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: GpButton(
                                label: 'Agregar',
                                variant: GpButtonVariant.outline,
                                compact: true,
                                icon: LucideIcons.shoppingCart,
                                onPressed: () {
                                  cart.addItem(p);
                                  GpToast.success(context, 'Agregado al carrito',
                                      detail: p.producto);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            GpButton(
                              label: 'Pagar',
                              compact: true,
                              onPressed: () {
                                cart.addItem(p);
                                context.go('/pagar');
                              },
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            }),
          if (_totalPages > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GpButton(
                  label: 'Anterior',
                  variant: GpButtonVariant.outline,
                  compact: true,
                  onPressed: _page > 0 ? () => _loadAll(_page - 1) : null,
                ),
                Text('Página ${_page + 1} de $_totalPages',
                    style: TextStyle(fontSize: 12, color: context.gpMuted)),
                GpButton(
                  label: 'Siguiente',
                  variant: GpButtonVariant.outline,
                  compact: true,
                  onPressed: _page + 1 < _totalPages
                      ? () => _loadAll(_page + 1)
                      : null,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _tabChip(String value, String label) {
    final selected = _tipoOperacion == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: GpColors.accent,
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? GpColors.accentForeground : context.gpForeground,
        ),
        onSelected: (_) {
          setState(() {
            _tipoOperacion = value;
            _categoria = '';
            _proveedor = '';
          });
          _loadAll(0);
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../shared/models/api_models.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gp_alert.dart';
import '../../../shared/widgets/gp_badge.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_confirm_dialog.dart';
import '../../../shared/widgets/gp_empty_state.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../../catalog/data/catalog_api.dart';
import '../data/admin_api.dart';

class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  final _searchCtrl = TextEditingController();
  final _minCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();
  String _estado = 'TODOS';
  String _tipoOperacion = '';
  String _idCategoria = '';
  String _ordenarPor = 'NOMBRE_ASC';
  bool _soloAbierto = false;
  bool _showFilters = false;

  List<CatProductModel> _products = [];
  final Set<String> _selectedIds = {};
  int _page = 0;
  int _totalPages = 0;
  int _totalElements = 0;
  bool _loading = true;
  bool _syncing = false;
  bool _busyBatch = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final minVal = double.tryParse(_minCtrl.text.trim());
      final maxVal = double.tryParse(_maxCtrl.text.trim());
      final res = await context.read<CatalogApi>().searchProducts({
        if (_searchCtrl.text.trim().isNotEmpty) 'busqueda': _searchCtrl.text.trim(),
        'incluirInactivos': true,
        'estado': _estado,
        if (_tipoOperacion.isNotEmpty) 'tipoOperacion': _tipoOperacion,
        if (_idCategoria.isNotEmpty) 'idCatTipoServicio': _idCategoria,
        if (_soloAbierto) 'soloMontoAbierto': true,
        'precioMin': ?minVal,
        'precioMax': ?maxVal,
        'ordenarPor': _ordenarPor,
        'page': page,
        'size': 15,
      });
      if (!mounted) return;
      setState(() {
        _products = res.contenido;
        _selectedIds.clear();
        _page = res.paginaActual;
        _totalPages = res.totalPaginas;
        _totalElements = res.totalElementos;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMsg = extractApiError(e).message;
          _products = [];
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeStatus(List<String> ids, String status) async {
    if (ids.isEmpty) return;
    setState(() => _busyBatch = true);
    try {
      final msg = await context.read<AdminApi>().changeProductsStatus(ids, status);
      if (!mounted) return;
      GpToast.success(context, msg);
      await _load(_page);
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'Error al cambiar estado',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _busyBatch = false);
    }
  }

  Future<void> _syncProducts() async {
    final confirmed = await showGpConfirmDialog(
      context: context,
      title: 'Sincronizar catálogo con GestoPago',
      description:
          'Se actualizará la base local con los productos publicados actualmente en el proveedor GestoPago.',
      confirmLabel: 'Sincronizar',
    );
    if (!confirmed || !mounted) return;
    setState(() => _syncing = true);
    try {
      final msg = await context.read<AdminApi>().syncProducts();
      if (!mounted) return;
      GpToast.success(context, 'Sincronización completada', detail: msg);
      await _load(0);
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'Error al sincronizar',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _deleteProduct(CatProductModel product) async {
    final confirmed = await showGpConfirmDialog(
      context: context,
      title: 'Eliminar producto',
      description:
          '¿Deseas eliminar "${product.producto}" (${product.idProducto}) del catálogo local?',
      confirmLabel: 'Eliminar',
      isDanger: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await context.read<AdminApi>().deleteProduct(product.idProducto);
      if (!mounted) return;
      GpToast.success(context, 'Producto eliminado');
      await _load(_page);
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'Error al eliminar',
            detail: extractApiError(e).message);
      }
    }
  }

  Future<void> _openFormModal({
    CatProductModel? existing,
    bool duplicate = false,
  }) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _ProductFormSheet(existing: existing, duplicate: duplicate),
    );
    if (saved == true && mounted) {
      await _load(_page);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => _load(_page),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Icon(LucideIcons.package, color: GpColors.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Administración de Productos ($_totalElements)',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: context.gpForeground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Filtra, activa/desactiva por lote, duplica, edita o sincroniza con GestoPago.',
            style: TextStyle(fontSize: 13, color: context.gpMuted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              GpButton(
                label: 'Nuevo',
                compact: true,
                icon: LucideIcons.plus,
                onPressed: () => _openFormModal(),
              ),
              GpButton(
                label: 'Sincronizar',
                variant: GpButtonVariant.outline,
                compact: true,
                icon: LucideIcons.refreshCw,
                isLoading: _syncing,
                onPressed: _syncProducts,
              ),
              GpButton(
                label: _showFilters ? 'Ocultar filtros' : 'Filtros avanzados',
                variant: GpButtonVariant.outline,
                compact: true,
                icon: LucideIcons.slidersHorizontal,
                onPressed: () => setState(() => _showFilters = !_showFilters),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GpCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Buscar producto, marca o ID',
                          hintText: 'Telcel, Netflix, CFE...',
                          prefixIcon: Icon(LucideIcons.search, size: 18),
                        ),
                        onSubmitted: (_) => _load(0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GpButton(
                      label: 'Buscar',
                      compact: true,
                      onPressed: () => _load(0),
                    ),
                  ],
                ),
                if (_showFilters) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _estado,
                          decoration:
                              const InputDecoration(labelText: 'Estado'),
                          items: const [
                            DropdownMenuItem(
                                value: 'TODOS', child: Text('Todos')),
                            DropdownMenuItem(
                                value: 'ACTIVE', child: Text('ACTIVE')),
                            DropdownMenuItem(
                                value: 'INACTIVE', child: Text('INACTIVE')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _estado = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _tipoOperacion,
                          decoration: const InputDecoration(labelText: 'Tipo'),
                          items: const [
                            DropdownMenuItem(value: '', child: Text('Todos')),
                            DropdownMenuItem(
                                value: 'RECARGA', child: Text('Recargas')),
                            DropdownMenuItem(
                                value: 'GIFTCARD', child: Text('Gift Cards')),
                            DropdownMenuItem(
                                value: 'PAGO_SERVICIO', child: Text('Servicios')),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _tipoOperacion = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _idCategoria,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Categoría'),
                    items: [
                      const DropdownMenuItem(
                          value: '', child: Text('Todas las categorías')),
                      ...GpValidators.categoriasGestoPago.map(
                        (c) => DropdownMenuItem(value: c.id, child: Text(c.label)),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _idCategoria = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _minCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Precio mín.'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _maxCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Precio máx.'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _ordenarPor,
                    decoration:
                        const InputDecoration(labelText: 'Ordenar por'),
                    items: const [
                      DropdownMenuItem(
                          value: 'NOMBRE_ASC', child: Text('Nombre A-Z')),
                      DropdownMenuItem(
                          value: 'PROVEEDOR_ASC', child: Text('Proveedor A-Z')),
                      DropdownMenuItem(
                          value: 'PRECIO_ASC', child: Text('Menor precio')),
                      DropdownMenuItem(
                          value: 'PRECIO_DESC', child: Text('Mayor precio')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _ordenarPor = v);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Solo monto abierto',
                        style: TextStyle(fontSize: 13)),
                    value: _soloAbierto,
                    onChanged: (v) => setState(() => _soloAbierto = v),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: GpButton(
                          label: 'Aplicar filtros',
                          compact: true,
                          onPressed: () => _load(0),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GpButton(
                        label: 'Limpiar',
                        variant: GpButtonVariant.outline,
                        compact: true,
                        onPressed: () {
                          _searchCtrl.clear();
                          _minCtrl.clear();
                          _maxCtrl.clear();
                          setState(() {
                            _estado = 'TODOS';
                            _tipoOperacion = '';
                            _idCategoria = '';
                            _ordenarPor = 'NOMBRE_ASC';
                            _soloAbierto = false;
                          });
                          _load(0);
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (_selectedIds.isNotEmpty) ...[
            const SizedBox(height: 10),
            GpCard(
              backgroundColor: GpColors.accent.withValues(alpha: 0.12),
              borderColor: GpColors.accent.withValues(alpha: 0.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_selectedIds.length} producto(s) seleccionado(s)',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: context.gpForeground,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: GpButton(
                          label: 'Activar lote',
                          compact: true,
                          isLoading: _busyBatch,
                          onPressed: () => _changeStatus(
                              _selectedIds.toList(), 'ACTIVE'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GpButton(
                          label: 'Desactivar lote',
                          variant: GpButtonVariant.danger,
                          compact: true,
                          isLoading: _busyBatch,
                          onPressed: () => _changeStatus(
                              _selectedIds.toList(), 'INACTIVE'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (_errorMsg != null) ...[
            const SizedBox(height: 12),
            GpAlert(message: _errorMsg!, type: GpAlertType.warning),
          ],
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: GpLoadingView(message: 'Cargando catálogo...'),
            )
          else if (_products.isEmpty)
            const GpEmptyState(
              icon: LucideIcons.package,
              title: 'Sin productos',
              description: 'No hay productos que coincidan con la búsqueda.',
            )
          else ...[
            for (final p in _products) ...[
              GpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _selectedIds.contains(p.idProducto),
                          onChanged: (checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedIds.add(p.idProducto);
                              } else {
                                _selectedIds.remove(p.idProducto);
                              }
                            });
                          },
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.servicio,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: context.gpMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                p.producto,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: context.gpForeground,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GpStatusBadge(
                          status: p.status == 'ACTIVE' ? 'ACTIVO' : 'INACTIVO',
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'ID: ${p.idProducto} · Serv: ${p.idServicio} · ${p.nombreCategoria}',
                      style: TextStyle(fontSize: 12, color: context.gpMuted),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.isVariableAmount
                          ? 'Monto abierto (mín. ${GpFormatters.currency(p.precio ?? 5)})'
                          : GpFormatters.currency(p.precio),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: GpColors.accentHover,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        GpButton(
                          label: p.status == 'ACTIVE' ? 'Desactivar' : 'Activar',
                          variant: GpButtonVariant.outline,
                          compact: true,
                          icon: LucideIcons.power,
                          onPressed: () => _changeStatus(
                            [p.idProducto],
                            p.status == 'ACTIVE' ? 'INACTIVE' : 'ACTIVE',
                          ),
                        ),
                        GpButton(
                          label: 'Duplicar',
                          variant: GpButtonVariant.outline,
                          compact: true,
                          icon: LucideIcons.copy,
                          onPressed: () =>
                              _openFormModal(existing: p, duplicate: true),
                        ),
                        GpButton(
                          label: 'Editar',
                          variant: GpButtonVariant.outline,
                          compact: true,
                          icon: LucideIcons.pencil,
                          onPressed: () => _openFormModal(existing: p),
                        ),
                        GpButton(
                          label: 'Eliminar',
                          variant: GpButtonVariant.danger,
                          compact: true,
                          icon: LucideIcons.trash2,
                          onPressed: () => _deleteProduct(p),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (_totalPages > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GpButton(
                    label: 'Anterior',
                    variant: GpButtonVariant.outline,
                    compact: true,
                    onPressed: _page > 0 ? () => _load(_page - 1) : null,
                  ),
                  Text(
                    'Página ${_page + 1} de $_totalPages',
                    style: TextStyle(fontSize: 12.5, color: context.gpMuted),
                  ),
                  GpButton(
                    label: 'Siguiente',
                    variant: GpButtonVariant.outline,
                    compact: true,
                    onPressed:
                        _page + 1 < _totalPages ? () => _load(_page + 1) : null,
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}

class _ProductFormSheet extends StatefulWidget {
  final CatProductModel? existing;
  final bool duplicate;
  const _ProductFormSheet({this.existing, this.duplicate = false});

  @override
  State<_ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends State<_ProductFormSheet> {
  late final TextEditingController _idProdCtrl;
  late final TextEditingController _idServCtrl;
  late final TextEditingController _servicioCtrl;
  late final TextEditingController _productoCtrl;
  late final TextEditingController _precioCtrl;
  late final TextEditingController _tipoRefCtrl;
  late final TextEditingController _legendCtrl;
  late String _idCat;
  late String _tipoFront;
  late String _status;
  late bool _hasDigitoVerificador;
  late bool _showAyuda;
  Map<String, String> _errors = {};
  bool _saving = false;

  bool get _isEdit => widget.existing != null && !widget.duplicate;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _idProdCtrl = TextEditingController(
      text: p == null
          ? ''
          : (widget.duplicate ? '${p.idProducto}_COPIA' : p.idProducto),
    );
    _idServCtrl = TextEditingController(text: p?.idServicio ?? '');
    _servicioCtrl = TextEditingController(text: p?.servicio ?? '');
    _productoCtrl = TextEditingController(
      text: p == null
          ? ''
          : (widget.duplicate ? '${p.producto} (Copia)' : p.producto),
    );
    _precioCtrl = TextEditingController(
      text: p?.precio != null ? p!.precio!.toStringAsFixed(2) : '0',
    );
    _tipoRefCtrl = TextEditingController(text: p?.tipoReferencia ?? '');
    _legendCtrl = TextEditingController(text: p?.legend ?? '');
    final validCats = GpValidators.categoriasGestoPago.map((c) => c.id).toSet();
    _idCat = p != null && validCats.contains(p.idCatTipoServicio)
        ? p.idCatTipoServicio
        : GpValidators.categoriasGestoPago.first.id;
    _tipoFront = (p?.tipoFront == '2') ? '2' : '1';
    _status = (p?.status == 'INACTIVE') ? 'INACTIVE' : 'ACTIVE';
    _hasDigitoVerificador = p?.hasDigitoVerificador ?? false;
    _showAyuda = p?.showAyuda ?? false;
  }

  @override
  void dispose() {
    for (final c in [
      _idProdCtrl,
      _idServCtrl,
      _servicioCtrl,
      _productoCtrl,
      _precioCtrl,
      _tipoRefCtrl,
      _legendCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final errs = <String, String>{};
    if (_idProdCtrl.text.trim().isEmpty) {
      errs['idProducto'] = 'El idProducto es obligatorio.';
    }
    if (_idServCtrl.text.trim().isEmpty) {
      errs['idServicio'] = 'El idServicio es obligatorio.';
    }
    if (_servicioCtrl.text.trim().isEmpty) {
      errs['servicio'] = 'El nombre de servicio/marca es obligatorio.';
    }
    if (_productoCtrl.text.trim().isEmpty) {
      errs['producto'] = 'El nombre del producto es obligatorio.';
    }
    final price = double.tryParse(_precioCtrl.text.trim());
    if (price == null || price < 0) {
      errs['precio'] = 'El precio debe ser numérico (>= 0).';
    }

    setState(() => _errors = errs);
    if (errs.isNotEmpty) return;

    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{
        'idProducto': _idProdCtrl.text.trim(),
        'idServicio': _idServCtrl.text.trim(),
        'servicio': _servicioCtrl.text.trim(),
        'producto': _productoCtrl.text.trim(),
        'precio': price,
        'idCatTipoServicio': _idCat,
        'tipoFront': _tipoFront,
        if (_tipoRefCtrl.text.trim().isNotEmpty)
          'tipoReferencia': _tipoRefCtrl.text.trim(),
        'hasDigitoVerificador': _hasDigitoVerificador,
        'showAyuda': _showAyuda,
        if (_legendCtrl.text.trim().isNotEmpty) 'legend': _legendCtrl.text.trim(),
        'status': _status,
      };
      if (_isEdit) {
        await context.read<AdminApi>().updateProduct(payload);
      } else {
        await context.read<AdminApi>().createProduct(payload);
      }
      if (!mounted) return;
      GpToast.success(
        context,
        _isEdit ? 'Producto actualizado' : 'Producto creado en catálogo',
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        GpToast.danger(
          context,
          'Error al guardar producto',
          detail: extractApiError(e).message,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.55,
        maxChildSize: 0.96,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
          children: [
            Text(
              _isEdit
                  ? 'Editar producto'
                  : (widget.duplicate ? 'Duplicar producto' : 'Nuevo producto'),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: context.gpForeground,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _idProdCtrl,
              enabled: !_isEdit,
              decoration: InputDecoration(
                labelText: 'ID Producto *',
                errorText: _errors['idProducto'],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _idServCtrl,
              decoration: InputDecoration(
                labelText: 'ID Servicio *',
                errorText: _errors['idServicio'],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _servicioCtrl,
              decoration: InputDecoration(
                labelText: 'Servicio / Compañía *',
                errorText: _errors['servicio'],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _productoCtrl,
              decoration: InputDecoration(
                labelText: 'Nombre del producto *',
                errorText: _errors['producto'],
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _precioCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Precio (0 si monto abierto) *',
                prefixText: '\$ ',
                errorText: _errors['precio'],
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _idCat,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Categoría *'),
              items: GpValidators.categoriasGestoPago
                  .map(
                    (c) => DropdownMenuItem(value: c.id, child: Text(c.label)),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _idCat = v);
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _tipoFront,
                    decoration: const InputDecoration(labelText: 'Tipo'),
                    items: const [
                      DropdownMenuItem(value: '1', child: Text('Precio fijo')),
                      DropdownMenuItem(
                          value: '2', child: Text('Monto abierto')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _tipoFront = v);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: const InputDecoration(labelText: 'Estado'),
                    items: const [
                      DropdownMenuItem(value: 'ACTIVE', child: Text('ACTIVE')),
                      DropdownMenuItem(
                          value: 'INACTIVE', child: Text('INACTIVE')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _status = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _tipoRefCtrl,
              decoration: const InputDecoration(
                labelText: 'Tipo de referencia (a, b, bc, c)',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Requiere dígito verificador'),
              value: _hasDigitoVerificador,
              onChanged: (v) => setState(() => _hasDigitoVerificador = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar imagen de ayuda'),
              value: _showAyuda,
              onChanged: (v) => setState(() => _showAyuda = v),
            ),
            TextField(
              controller: _legendCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Leyenda / Instrucciones (opcional)',
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GpButton(
                    label: 'Cancelar',
                    variant: GpButtonVariant.outline,
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GpButton(
                    label: _isEdit ? 'Guardar cambios' : 'Crear producto',
                    isLoading: _saving,
                    onPressed: _save,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

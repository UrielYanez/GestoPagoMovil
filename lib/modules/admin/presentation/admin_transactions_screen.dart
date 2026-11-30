import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../shared/models/api_models.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gp_alert.dart';
import '../../../shared/widgets/gp_badge.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_empty_state.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../../../shared/widgets/gp_transaction_detail_sheet.dart';
import '../data/admin_api.dart';

class AdminTransactionsScreen extends StatefulWidget {
  const AdminTransactionsScreen({super.key});

  @override
  State<AdminTransactionsScreen> createState() =>
      _AdminTransactionsScreenState();
}

class _AdminTransactionsScreenState extends State<AdminTransactionsScreen> {
  final _correoCtrl = TextEditingController();
  final _cuentaCtrl = TextEditingController();
  final _upcCtrl = TextEditingController();
  final _busquedaCtrl = TextEditingController();
  final _montoMinCtrl = TextEditingController();
  final _montoMaxCtrl = TextEditingController();
  final _fechaInicioCtrl = TextEditingController();
  final _fechaFinCtrl = TextEditingController();
  String _estado = 'TODOS';
  bool _showFilters = false;

  List<ComprobantePagoModel> _items = [];
  int _page = 0;
  int _totalPages = 0;
  int _totalElements = 0;
  bool _loading = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  @override
  void dispose() {
    _correoCtrl.dispose();
    _cuentaCtrl.dispose();
    _upcCtrl.dispose();
    _busquedaCtrl.dispose();
    _montoMinCtrl.dispose();
    _montoMaxCtrl.dispose();
    _fechaInicioCtrl.dispose();
    _fechaFinCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final minM = double.tryParse(_montoMinCtrl.text.trim());
      final maxM = double.tryParse(_montoMaxCtrl.text.trim());
      final res = await context.read<AdminApi>().searchTransactions(
            correo: _correoCtrl.text,
            numeroCuenta: _cuentaCtrl.text,
            upc: _upcCtrl.text,
            busqueda: _busquedaCtrl.text,
            estado: _estado,
            montoMin: minM,
            montoMax: maxM,
            fechaInicio: _fechaInicioCtrl.text,
            fechaFin: _fechaFinCtrl.text,
            page: page,
            size: 15,
          );
      if (!mounted) return;
      setState(() {
        _items = res.contenido;
        _page = res.paginaActual;
        _totalPages = res.totalPaginas;
        _totalElements = res.totalElementos;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMsg = extractApiError(e).message;
          _items = [];
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _conciliate(ComprobantePagoModel tx) async {
    try {
      final updated =
          await context.read<AdminApi>().conciliateTransaction(tx.upc);
      if (!mounted) return;
      GpToast.success(context, 'Conciliación completada',
          detail: 'Estado actual: ${updated.estadoTransaccion}');
      await _load(_page);
    } catch (e) {
      if (mounted) {
        GpToast.danger(
          context,
          'No se pudo conciliar',
          detail: extractApiError(e).message,
        );
      }
    }
  }

  Future<void> _pickDate(TextEditingController ctrl) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(ctrl.text) ?? now,
      firstDate: DateTime(2024, 1, 1),
      lastDate: now.add(const Duration(days: 1)),
    );
    if (picked != null) {
      ctrl.text = picked.toIso8601String().split('T').first;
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
              const Icon(LucideIcons.arrowLeftRight,
                  color: GpColors.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Auditoría Global de Pagos ($_totalElements)',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: context.gpForeground,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Filtros avanzados',
                icon: Icon(
                  LucideIcons.slidersHorizontal,
                  color: _showFilters ? GpColors.accent : context.gpMuted,
                ),
                onPressed: () => setState(() => _showFilters = !_showFilters),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Pagos exitosos, rechazos con motivo, conciliación administrativa y comprobantes PDF.',
            style: TextStyle(fontSize: 13, color: context.gpMuted),
          ),
          const SizedBox(height: 12),
          GpCard(
            child: Column(
              children: [
                TextField(
                  controller: _busquedaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Producto, servicio, teléfono o referencia',
                    hintText: 'Telcel, Netflix, 428...',
                    prefixIcon: Icon(LucideIcons.search, size: 18),
                  ),
                  onSubmitted: (_) => _load(0),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _estado,
                  decoration: const InputDecoration(labelText: 'Estado'),
                  items: const [
                    DropdownMenuItem(value: 'TODOS', child: Text('Todos')),
                    DropdownMenuItem(value: 'EXITOSA', child: Text('Exitosas')),
                    DropdownMenuItem(
                        value: 'RECHAZADA', child: Text('Rechazadas')),
                    DropdownMenuItem(
                      value: 'PENDIENTE_CONCILIACION',
                      child: Text('Pendientes'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      setState(() => _estado = v);
                      _load(0);
                    }
                  },
                ),
                if (_showFilters) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: _correoCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Correo del titular',
                      hintText: 'usuario@correo.com',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _cuentaCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                              labelText: 'Número de cuenta'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _upcCtrl,
                          decoration: const InputDecoration(labelText: 'UPC'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _montoMinCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Monto mín.'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _montoMaxCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Monto máx.'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _fechaInicioCtrl,
                          readOnly: true,
                          onTap: () => _pickDate(_fechaInicioCtrl),
                          decoration: const InputDecoration(
                            labelText: 'Fecha inicio',
                            hintText: 'YYYY-MM-DD',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _fechaFinCtrl,
                          readOnly: true,
                          onTap: () => _pickDate(_fechaFinCtrl),
                          decoration: const InputDecoration(
                            labelText: 'Fecha fin',
                            hintText: 'YYYY-MM-DD',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: GpButton(
                        label: 'Filtrar',
                        compact: true,
                        icon: LucideIcons.search,
                        onPressed: () => _load(0),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GpButton(
                      label: 'Limpiar',
                      variant: GpButtonVariant.outline,
                      compact: true,
                      onPressed: () {
                        _correoCtrl.clear();
                        _cuentaCtrl.clear();
                        _upcCtrl.clear();
                        _busquedaCtrl.clear();
                        _montoMinCtrl.clear();
                        _montoMaxCtrl.clear();
                        _fechaInicioCtrl.clear();
                        _fechaFinCtrl.clear();
                        setState(() => _estado = 'TODOS');
                        _load(0);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 12),
            GpAlert(message: _errorMsg!, type: GpAlertType.danger),
          ],
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: GpLoadingView(message: 'Cargando transacciones...'),
            )
          else if (_items.isEmpty)
            const GpEmptyState(
              icon: LucideIcons.receiptText,
              title: 'Sin transacciones',
              description: 'No se encontraron pagos con los filtros indicados.',
            )
          else ...[
            for (final tx in _items) ...[
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => showTransactionDetailSheet(
                  context,
                  tx,
                  onConciliate: tx.estadoTransaccion == 'PENDIENTE_CONCILIACION'
                      ? () => _conciliate(tx)
                      : null,
                ),
                child: GpCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tx.nombreProducto ??
                                      'Producto #${tx.idProducto}',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: context.gpForeground,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${tx.correoTitular ?? tx.nombreTitular ?? 'Titular'} · Cta ${tx.numeroCuenta}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.gpMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GpStatusBadge(status: tx.estadoTransaccion),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            GpFormatters.dateTime(tx.fechaTransaccion),
                            style: TextStyle(
                              fontSize: 11.5,
                              color: context.gpMuted,
                            ),
                          ),
                          Text(
                            GpFormatters.currency(tx.monto),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: context.gpForeground,
                            ),
                          ),
                        ],
                      ),
                      if (tx.mensajeRespuesta != null &&
                          tx.mensajeRespuesta!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          tx.mensajeRespuesta!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style:
                              TextStyle(fontSize: 11.5, color: context.gpMuted),
                        ),
                      ],
                    ],
                  ),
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

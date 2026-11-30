import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../shared/models/api_models.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/utils/receipt_pdf_service.dart';
import '../../../shared/widgets/gp_badge.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_empty_state.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../data/accounts_api.dart';

class DepositsHistoryScreen extends StatefulWidget {
  const DepositsHistoryScreen({super.key});

  @override
  State<DepositsHistoryScreen> createState() => _DepositsHistoryScreenState();
}

class _DepositsHistoryScreenState extends State<DepositsHistoryScreen> {
  HistorialDepositosResponseModel? _data;
  List<CuentaModel> _cuentas = [];
  bool _loading = true;
  int _page = 0;

  String _selectedAccount = '';
  String _orden = 'FECHA_DESC';
  final _busquedaCtrl = TextEditingController();
  final _minCtrl = TextEditingController();
  final _maxCtrl = TextEditingController();
  String _fechaInicio = '';
  String _fechaFin = '';

  @override
  void initState() {
    super.initState();
    _initLoad();
  }

  @override
  void dispose() {
    _busquedaCtrl.dispose();
    _minCtrl.dispose();
    _maxCtrl.dispose();
    super.dispose();
  }

  Future<void> _initLoad() async {
    try {
      final list = await context.read<AccountsApi>().getMyAccounts();
      if (mounted) setState(() => _cuentas = list);
    } catch (_) {}
    await _loadHistory(0);
  }

  Future<void> _loadHistory(int page) async {
    setState(() => _loading = true);
    try {
      final minVal = GpValidators.parseFormattedNumber(_minCtrl.text);
      final maxVal = GpValidators.parseFormattedNumber(_maxCtrl.text);
      final payload = GpValidators.stripEmptyOptionals({
        'numeroCuenta': _selectedAccount,
        'montoMin': minVal,
        'montoMax': maxVal,
        'fechaInicio': _fechaInicio.isNotEmpty ? '${_fechaInicio}T00:00:00' : null,
        'fechaFin': _fechaFin.isNotEmpty ? '${_fechaFin}T23:59:59' : null,
        'busqueda': _busquedaCtrl.text,
        'ordenarPor': _orden,
        'page': page,
        'size': 10,
      });
      final res = await context.read<AccountsApi>().getDepositHistory(payload);
      if (!mounted) return;
      setState(() {
        _data = res;
        _page = res.pagina.paginaActual;
      });
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'Error al cargar depósitos',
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
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
              18, 16, 18, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Filtrar depósitos',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: ctx.gpForeground,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedAccount,
                  decoration: const InputDecoration(labelText: 'Cuenta'),
                  items: [
                    const DropdownMenuItem(
                        value: '', child: Text('Todas mis cuentas')),
                    ..._cuentas.map((c) => DropdownMenuItem(
                          value: c.numeroCuenta,
                          child: Text(c.numeroCuenta),
                        )),
                  ],
                  onChanged: (v) => setSheet(() => _selectedAccount = v ?? ''),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [ThousandsCommaInputFormatter()],
                        decoration: const InputDecoration(
                            labelText: 'Monto mín.', prefixText: '\$ '),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _maxCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [ThousandsCommaInputFormatter()],
                        decoration: const InputDecoration(
                            labelText: 'Monto máx.', prefixText: '\$ '),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(LucideIcons.calendar, size: 15),
                        label: Text(
                            _fechaInicio.isEmpty ? 'Desde' : _fechaInicio),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setSheet(() => _fechaInicio =
                                '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(LucideIcons.calendar, size: 15),
                        label: Text(_fechaFin.isEmpty ? 'Hasta' : _fechaFin),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: DateTime.now(),
                            firstDate: DateTime(2024),
                            lastDate: DateTime.now(),
                          );
                          if (picked != null) {
                            setSheet(() => _fechaFin =
                                '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}');
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _orden,
                  decoration: const InputDecoration(labelText: 'Ordenar por'),
                  items: const [
                    DropdownMenuItem(
                        value: 'FECHA_DESC', child: Text('Más recientes')),
                    DropdownMenuItem(
                        value: 'FECHA_ASC', child: Text('Más antiguos')),
                    DropdownMenuItem(
                        value: 'MONTO_DESC', child: Text('Mayor monto')),
                    DropdownMenuItem(
                        value: 'MONTO_ASC', child: Text('Menor monto')),
                  ],
                  onChanged: (v) => setSheet(() => _orden = v ?? 'FECHA_DESC'),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GpButton(
                        label: 'Limpiar',
                        variant: GpButtonVariant.outline,
                        compact: true,
                        onPressed: () {
                          setState(() {
                            _selectedAccount = '';
                            _orden = 'FECHA_DESC';
                            _minCtrl.clear();
                            _maxCtrl.clear();
                            _busquedaCtrl.clear();
                            _fechaInicio = '';
                            _fechaFin = '';
                          });
                          Navigator.of(ctx).pop();
                          _loadHistory(0);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GpButton(
                        label: 'Aplicar filtros',
                        compact: true,
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          _loadHistory(0);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDepositDetail(DepositoCuentaModel dep) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  dep.folio,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: ctx.gpForeground,
                  ),
                ),
                const GpStatusBadge(status: 'EXITOSA', customLabel: 'APLICADO'),
              ],
            ),
            const SizedBox(height: 12),
            _row(ctx, 'Cuenta', dep.numeroCuenta),
            _row(ctx, 'Monto abonado', '+${GpFormatters.currency(dep.monto)}'),
            _row(ctx, 'Saldo anterior',
                GpFormatters.currency(dep.saldoAnterior)),
            _row(ctx, 'Saldo nuevo', GpFormatters.currency(dep.saldoNuevo)),
            _row(ctx, 'Concepto', dep.concepto ?? 'Ingreso de saldo'),
            _row(ctx, 'Origen', GpFormatters.depositOriginLabel(dep.origen)),
            _row(ctx, 'Fecha', GpFormatters.dateTime(dep.fechaDeposito)),
            const SizedBox(height: 16),
            GpButton(
              label: 'Descargar / compartir PDF',
              icon: LucideIcons.fileDown,
              fullWidth: true,
              onPressed: () => ReceiptPdfService.shareDepositPdf(dep),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext ctx, String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: TextStyle(fontSize: 12.5, color: ctx.gpMuted)),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: ctx.gpForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _data?.pagina.contenido ?? [];
    final totalPages = _data?.pagina.totalPaginas ?? 0;

    return RefreshIndicator(
      onRefresh: () => _loadHistory(_page),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Historial de depósitos',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: context.gpForeground,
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
            controller: _busquedaCtrl,
            onSubmitted: (_) => _loadHistory(0),
            decoration: InputDecoration(
              hintText: 'Buscar por folio o concepto...',
              prefixIcon: const Icon(LucideIcons.search, size: 18),
              suffixIcon: IconButton(
                icon: const Icon(LucideIcons.arrowRight, size: 18),
                onPressed: () => _loadHistory(0),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_data != null)
            Row(
              children: [
                Expanded(
                  child: GpCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total abonado',
                            style: TextStyle(
                                fontSize: 11, color: context.gpMuted)),
                        const SizedBox(height: 2),
                        Text(
                          GpFormatters.currency(_data!.totalDepositado),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: GpColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GpCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Operaciones',
                            style: TextStyle(
                                fontSize: 11, color: context.gpMuted)),
                        const SizedBox(height: 2),
                        Text(
                          '${_data!.totalOperaciones}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: context.gpForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: GpLoadingView(message: 'Consultando depósitos...'),
            )
          else if (items.isEmpty)
            const GpEmptyState(
              icon: LucideIcons.arrowDownToLine,
              title: 'Sin depósitos registrados',
              description: 'No hay ingresos de saldo con los filtros seleccionados.',
            )
          else
            ...items.map(
              (dep) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _showDepositDetail(dep),
                  child: GpCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dep.concepto?.isNotEmpty == true
                                    ? dep.concepto!
                                    : GpFormatters.depositOriginLabel(
                                        dep.origen),
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: context.gpForeground,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${dep.folio} · ${dep.numeroCuenta}',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 11.5,
                                  color: context.gpMuted,
                                ),
                              ),
                              Text(
                                GpFormatters.dateTime(dep.fechaDeposito),
                                style: TextStyle(
                                    fontSize: 11.5, color: context.gpMuted),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '+${GpFormatters.currency(dep.monto)}',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: GpColors.success,
                              ),
                            ),
                            Text(
                              'Saldo: ${GpFormatters.currency(dep.saldoNuevo)}',
                              style: TextStyle(
                                  fontSize: 11, color: context.gpMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (totalPages > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GpButton(
                  label: 'Anterior',
                  variant: GpButtonVariant.outline,
                  compact: true,
                  onPressed:
                      _page > 0 ? () => _loadHistory(_page - 1) : null,
                ),
                Text('Página ${_page + 1} de $totalPages',
                    style: TextStyle(fontSize: 12, color: context.gpMuted)),
                GpButton(
                  label: 'Siguiente',
                  variant: GpButtonVariant.outline,
                  compact: true,
                  onPressed: _page + 1 < totalPages
                      ? () => _loadHistory(_page + 1)
                      : null,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

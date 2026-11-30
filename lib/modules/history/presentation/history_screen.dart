import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../shared/models/api_models.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gp_badge.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_empty_state.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../../../shared/widgets/gp_transaction_detail_sheet.dart';
import '../../accounts/data/accounts_api.dart';
import '../data/history_api.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _estado = 'TODAS';
  String _selectedAccount = '';
  int _page = 0;
  bool _loading = true;
  List<CuentaModel> _cuentas = [];
  PaginatedResponse<ComprobantePagoModel>? _data;

  @override
  void initState() {
    super.initState();
    _initLoad();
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
      final res = await context.read<HistoryApi>().getHistory(
            numeroCuenta: _selectedAccount.isEmpty ? null : _selectedAccount,
            estado: _estado == 'TODAS' ? null : _estado,
            page: page,
            size: 10,
          );
      if (!mounted) return;
      setState(() {
        _data = res;
        _page = res.paginaActual;
      });
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'No se pudo cargar el historial',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _conciliate(ComprobantePagoModel tx) async {
    try {
      final updated = await context.read<HistoryApi>().conciliate(upc: tx.upc);
      if (!mounted) return;
      GpToast.success(context, 'Conciliación completada',
          detail: 'Estado actual: ${updated.estadoTransaccion}');
      await context.read<AuthProvider>().refreshSession();
      await _loadHistory(_page);
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'No se pudo conciliar',
            detail: extractApiError(e).message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _data?.contenido ?? [];
    final totalPages = _data?.totalPaginas ?? 0;

    return RefreshIndicator(
      onRefresh: () => _loadHistory(_page),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Historial y conciliación',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: context.gpForeground,
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedAccount,
            decoration: const InputDecoration(labelText: 'Filtrar por cuenta'),
            items: [
              const DropdownMenuItem(value: '', child: Text('Todas mis cuentas')),
              ..._cuentas.map((c) => DropdownMenuItem(
                    value: c.numeroCuenta,
                    child: Text(c.numeroCuenta),
                  )),
            ],
            onChanged: (v) {
              setState(() => _selectedAccount = v ?? '');
              _loadHistory(0);
            },
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _chip('TODAS', 'Todas'),
                _chip('EXITOSA', 'Exitosas'),
                _chip('RECHAZADA', 'Rechazadas'),
                _chip('PENDIENTE_CONCILIACION', 'Pendientes'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: GpLoadingView(message: 'Cargando operaciones...'),
            )
          else if (items.isEmpty)
            const GpEmptyState(
              icon: LucideIcons.history,
              title: 'Sin transacciones',
              description: 'No hay operaciones registradas para este filtro.',
            )
          else
            ...items.map(
              (tx) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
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
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                tx.nombreProducto ?? 'Producto #${tx.idProducto}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: context.gpForeground,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GpStatusBadge(status: tx.estadoTransaccion),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${tx.nombreServicio ?? 'Servicio'} · UPC: ${tx.upc}',
                          style: TextStyle(fontSize: 11.5, color: context.gpMuted),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              GpFormatters.dateTime(tx.fechaTransaccion),
                              style: TextStyle(
                                  fontSize: 11.5, color: context.gpMuted),
                            ),
                            Text(
                              GpFormatters.currency(tx.monto),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: context.isDark
                                    ? GpColors.accent
                                    : context.gpForeground,
                              ),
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
                  onPressed: _page > 0 ? () => _loadHistory(_page - 1) : null,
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

  Widget _chip(String value, String label) {
    final selected = _estado == value;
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
          setState(() => _estado = value);
          _loadHistory(0);
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../../../shared/widgets/gp_empty_state.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../data/admin_api.dart';

class AdminAccountsScreen extends StatefulWidget {
  const AdminAccountsScreen({super.key});

  @override
  State<AdminAccountsScreen> createState() => _AdminAccountsScreenState();
}

class _AdminAccountsScreenState extends State<AdminAccountsScreen> {
  final _numFilterCtrl = TextEditingController();
  List<CuentaModel> _accounts = [];
  int _page = 0;
  int _totalPages = 0;
  bool _loading = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  @override
  void dispose() {
    _numFilterCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final res = await context.read<AdminApi>().searchAccounts(
            numeroCuenta: _numFilterCtrl.text,
            page: page,
            size: 15,
          );
      if (!mounted) return;
      setState(() {
        _accounts = res.contenido;
        _page = res.paginaActual;
        _totalPages = res.totalPaginas;
      });
    } catch (e) {
      if (!mounted) return;
      final info = extractApiError(e);
      if (info.status == 404) {
        setState(() {
          _accounts = [];
          _totalPages = 0;
        });
      } else {
        setState(() {
          _errorMsg = info.message;
          _accounts = [];
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openCreateDialog() async {
    final clienteIdCtrl = TextEditingController();
    String? err;
    bool submitting = false;

    final created = await showDialog<CuentaModel?>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Row(
            children: [
              Icon(LucideIcons.plus, color: GpColors.accent, size: 20),
              SizedBox(width: 8),
              Expanded(child: Text('Abrir cuenta a cliente')),
            ],
          ),
          content: TextField(
            controller: clienteIdCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'ID numérico del cliente *',
              hintText: 'Ej. 12',
              errorText: err,
            ),
          ),
          actions: [
            GpButton(
              label: 'Cancelar',
              variant: GpButtonVariant.outline,
              compact: true,
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
            ),
            GpButton(
              label: 'Abrir cuenta',
              compact: true,
              isLoading: submitting,
              onPressed: () async {
                final id = int.tryParse(clienteIdCtrl.text.trim());
                if (id == null || id <= 0) {
                  setModalState(() => err = 'Ingresa un clienteId numérico válido.');
                  return;
                }
                setModalState(() {
                  err = null;
                  submitting = true;
                });
                try {
                  final acc =
                      await context.read<AdminApi>().createAccountForClient(id);
                  if (ctx.mounted) Navigator.of(ctx).pop(acc);
                } catch (e) {
                  setModalState(() => submitting = false);
                  if (ctx.mounted) {
                    GpToast.danger(
                      ctx,
                      'Error al crear cuenta',
                      detail: extractApiError(e).message,
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
    clienteIdCtrl.dispose();
    if (created != null && mounted) {
      GpToast.success(
        context,
        'Cuenta creada',
        detail: 'Número: ${created.numeroCuenta}',
      );
      await _load(0);
    }
  }

  Future<void> _openDepositDialog(CuentaModel account) async {
    final montoCtrl = TextEditingController(text: '500');
    final conceptoCtrl = TextEditingController();
    String? err;
    bool submitting = false;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Row(
            children: [
              Icon(LucideIcons.arrowDownToLine, color: GpColors.accent, size: 20),
              SizedBox(width: 8),
              Expanded(child: Text('Abonar saldo')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cuenta ${account.numeroCuenta} · ${account.nombreCliente}',
                style: TextStyle(fontSize: 12.5, color: ctx.gpMuted),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: montoCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [ThousandsCommaInputFormatter()],
                decoration: InputDecoration(
                  labelText: 'Monto a depositar (MXN) *',
                  prefixText: '\$ ',
                  errorText: err,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: conceptoCtrl,
                decoration: const InputDecoration(
                  labelText: 'Concepto (opcional)',
                  hintText: 'Abono administrativo',
                ),
              ),
            ],
          ),
          actions: [
            GpButton(
              label: 'Cancelar',
              variant: GpButtonVariant.outline,
              compact: true,
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(false),
            ),
            GpButton(
              label: 'Abonar',
              compact: true,
              isLoading: submitting,
              onPressed: () async {
                final valErr = GpValidators.validateDepositAmount(montoCtrl.text);
                if (valErr != null) {
                  setModalState(() => err = valErr);
                  return;
                }
                final amount =
                    GpValidators.parseFormattedNumber(montoCtrl.text) ?? 0;
                setModalState(() {
                  err = null;
                  submitting = true;
                });
                try {
                  await context.read<AdminApi>().depositToAccount(
                        numeroCuenta: account.numeroCuenta,
                        monto: amount,
                        concepto: conceptoCtrl.text,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  setModalState(() => submitting = false);
                  if (ctx.mounted) {
                    GpToast.danger(
                      ctx,
                      'No se pudo abonar',
                      detail: extractApiError(e).message,
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
    montoCtrl.dispose();
    conceptoCtrl.dispose();
    if (updated == true && mounted) {
      GpToast.success(context, 'Depósito acreditado');
      await _load(_page);
    }
  }

  Future<void> _openAdjustDialog(CuentaModel account) async {
    final saldoCtrl = TextEditingController(
      text: account.saldo.toStringAsFixed(2),
    );
    String estatus = account.estatus;
    String? err;
    bool submitting = false;

    final updated = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text('Ajustar ${account.numeroCuenta}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: saldoCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [ThousandsCommaInputFormatter()],
                decoration: InputDecoration(
                  labelText: 'Nuevo saldo (MXN)',
                  prefixText: '\$ ',
                  errorText: err,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: estatus,
                decoration: const InputDecoration(labelText: 'Estatus'),
                items: GpValidators.estatusCuentaOptions
                    .map(
                      (o) => DropdownMenuItem(value: o.id, child: Text(o.label)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => estatus = v);
                },
              ),
            ],
          ),
          actions: [
            GpButton(
              label: 'Cancelar',
              variant: GpButtonVariant.outline,
              compact: true,
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(false),
            ),
            GpButton(
              label: 'Actualizar',
              compact: true,
              isLoading: submitting,
              onPressed: () async {
                final parsedSaldo =
                    GpValidators.parseFormattedNumber(saldoCtrl.text);
                if (parsedSaldo == null || parsedSaldo < 0) {
                  setModalState(
                    () => err = 'El saldo debe ser mayor o igual a cero.',
                  );
                  return;
                }
                setModalState(() {
                  err = null;
                  submitting = true;
                });
                try {
                  await context.read<AdminApi>().updateAccount(
                        numeroCuenta: account.numeroCuenta,
                        saldo: parsedSaldo,
                        estatus: estatus,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop(true);
                } catch (e) {
                  setModalState(() => submitting = false);
                  if (ctx.mounted) {
                    GpToast.danger(
                      ctx,
                      'Error al ajustar cuenta',
                      detail: extractApiError(e).message,
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
    saldoCtrl.dispose();
    if (updated == true && mounted) {
      GpToast.success(context, 'Cuenta actualizada');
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
              const Icon(LucideIcons.wallet, color: GpColors.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cuentas Bancarias',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: context.gpForeground,
                  ),
                ),
              ),
              GpButton(
                label: 'Nueva',
                compact: true,
                icon: LucideIcons.plus,
                onPressed: _openCreateDialog,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Administra saldos, bloqueos y aperturas de cuentas para cualquier cliente.',
            style: TextStyle(fontSize: 13, color: context.gpMuted),
          ),
          const SizedBox(height: 12),
          GpCard(
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _numFilterCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Número de cuenta',
                      hintText: '10 dígitos',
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
          ),
          if (_errorMsg != null) ...[
            const SizedBox(height: 12),
            GpAlert(message: _errorMsg!, type: GpAlertType.warning),
          ],
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: GpLoadingView(message: 'Cargando cuentas...'),
            )
          else if (_accounts.isEmpty)
            const GpEmptyState(
              icon: LucideIcons.wallet,
              title: 'Sin cuentas',
              description: 'No se encontraron cuentas con ese criterio.',
            )
          else ...[
            for (final acc in _accounts) ...[
              GpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                acc.numeroCuenta,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  fontFamily: 'monospace',
                                  color: context.gpForeground,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${acc.nombreCliente} · Cliente #${acc.clienteId}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.gpMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GpStatusBadge(status: acc.estatus),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      GpFormatters.currency(acc.saldo),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: context.gpForeground,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: GpButton(
                            label: 'Abonar',
                            compact: true,
                            icon: LucideIcons.arrowDownToLine,
                            onPressed: acc.estatus == 'ACTIVA'
                                ? () => _openDepositDialog(acc)
                                : null,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: GpButton(
                            label: 'Ajustar',
                            variant: GpButtonVariant.outline,
                            compact: true,
                            icon: LucideIcons.settings2,
                            onPressed: () => _openAdjustDialog(acc),
                          ),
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

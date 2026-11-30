import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/auth/auth_provider.dart';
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
import '../../../shared/widgets/gp_toast.dart';
import '../data/accounts_api.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  List<CuentaModel> _cuentas = [];
  bool _loading = true;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await context.read<AccountsApi>().getMyAccounts();
      if (!mounted) return;
      setState(() => _cuentas = list);
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'No se pudieron cargar tus cuentas',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createAccount() async {
    setState(() => _creating = true);
    try {
      await context.read<AccountsApi>().createAccount();
      if (!mounted) return;
      GpToast.success(context, 'Nueva cuenta creada');
      await _load();
      if (mounted) await context.read<AuthProvider>().refreshSession();
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'No se pudo abrir la cuenta',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _openDepositModal(CuentaModel cuenta) async {
    final montoCtrl = TextEditingController();
    final conceptoCtrl = TextEditingController();
    String? montoError;
    bool submitting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Row(
            children: [
              const Icon(LucideIcons.arrowDownToLine,
                  color: GpColors.accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ingresar saldo',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: ctx.gpForeground,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Cuenta ${cuenta.numeroCuenta}\nSaldo actual: ${GpFormatters.currency(cuenta.saldo)}',
                style: TextStyle(fontSize: 12.5, color: ctx.gpMuted),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: montoCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [ThousandsCommaInputFormatter()],
                onChanged: (_) => setModalState(() => montoError = null),
                decoration: InputDecoration(
                  labelText: 'Monto a ingresar (MXN) *',
                  hintText: 'Ej. 1,500.00',
                  prefixText: '\$ ',
                  errorText: montoError,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: conceptoCtrl,
                decoration: const InputDecoration(
                  labelText: 'Concepto (opcional)',
                  hintText: 'Ej. Recarga de saldo personal',
                ),
              ),
            ],
          ),
          actions: [
            GpButton(
              label: 'Cancelar',
              variant: GpButtonVariant.outline,
              compact: true,
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
            ),
            GpButton(
              label: 'Abonar',
              compact: true,
              isLoading: submitting,
              onPressed: () async {
                final err = GpValidators.validateDepositAmount(montoCtrl.text);
                if (err != null) {
                  setModalState(() => montoError = err);
                  return;
                }
                final amount = GpValidators.parseFormattedNumber(montoCtrl.text);
                if (amount == null) return;
                setModalState(() => submitting = true);
                try {
                  await context.read<AccountsApi>().deposit(
                        numeroCuenta: cuenta.numeroCuenta,
                        monto: amount,
                        concepto: conceptoCtrl.text,
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (!mounted) return;
                  GpToast.success(
                    context,
                    'Saldo acreditado',
                    detail:
                        'Se abonaron ${GpFormatters.currency(amount)}. Te enviamos el comprobante por correo.',
                  );
                  await _load();
                  if (mounted) await context.read<AuthProvider>().refreshSession();
                } catch (e) {
                  setModalState(() {
                    submitting = false;
                    montoError = extractApiError(e).message;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
    montoCtrl.dispose();
    conceptoCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _cuentas.where((c) => c.estatus == 'ACTIVA').length;
    final totalSaldo = _cuentas
        .where((c) => c.estatus == 'ACTIVA')
        .fold<double>(0, (sum, c) => sum + c.saldo);

    if (_loading) {
      return const GpLoadingView(message: 'Cargando tus cuentas...');
    }

    return RefreshIndicator(
      onRefresh: _load,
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
                      'Mis cuentas',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: context.gpForeground,
                      ),
                    ),
                    Text(
                      'Saldo global: ${GpFormatters.currency(totalSaldo)}',
                      style: TextStyle(fontSize: 13, color: context.gpMuted),
                    ),
                  ],
                ),
              ),
              GpButton(
                label: 'Nueva',
                icon: LucideIcons.plus,
                compact: true,
                isLoading: _creating,
                onPressed: activeCount >= 5 ? null : _createAccount,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: GpButton(
              label: 'Ver historial de depósitos',
              variant: GpButtonVariant.outline,
              icon: LucideIcons.history,
              compact: true,
              onPressed: () => context.go('/depositos'),
            ),
          ),
          const SizedBox(height: 16),
          if (_cuentas.isEmpty)
            GpEmptyState(
              icon: LucideIcons.wallet,
              title: 'Sin cuentas registradas',
              description: 'Abre tu primera cuenta para empezar a abonar saldo y pagar servicios.',
              action: GpButton(
                label: 'Abrir cuenta',
                onPressed: _createAccount,
              ),
            )
          else
            ..._cuentas.map(
              (c) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: GpCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CUENTA BANCARIA',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.gpMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              SelectableText(
                                c.numeroCuenta,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: context.gpForeground,
                                ),
                              ),
                            ],
                          ),
                          GpStatusBadge(status: c.estatus),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Saldo disponible',
                                style: TextStyle(
                                    fontSize: 12, color: context.gpMuted),
                              ),
                              Text(
                                GpFormatters.currency(c.saldo),
                                style: TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800,
                                  color: context.isDark
                                      ? GpColors.accent
                                      : context.gpForeground,
                                ),
                              ),
                            ],
                          ),
                          if (c.estatus == 'ACTIVA')
                            GpButton(
                              label: 'Ingresar saldo',
                              icon: LucideIcons.plus,
                              compact: true,
                              onPressed: () => _openDepositModal(c),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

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
import '../../../shared/utils/receipt_pdf_service.dart';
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
  int _tab = 0; // 0 = Cuentas, 1 = Auditoría Depósitos
  bool _showFilters = false;

  // Cuentas
  final _numFilterCtrl = TextEditingController();
  final _titularCtrl = TextEditingController();
  final _clienteIdCtrl = TextEditingController();
  final _saldoMinCtrl = TextEditingController();
  final _saldoMaxCtrl = TextEditingController();
  String _estatusFiltro = 'TODOS';
  String _ordenCuentas = 'RECIENTES';
  List<CuentaModel> _accounts = [];
  int _page = 0;
  int _totalPages = 0;
  int _totalElements = 0;
  bool _loading = true;
  bool _busyToggle = false;
  String? _errorMsg;

  // Depósitos
  final _depCuentaCtrl = TextEditingController();
  final _depBusquedaCtrl = TextEditingController();
  final _depMinCtrl = TextEditingController();
  final _depMaxCtrl = TextEditingController();
  HistorialDepositosResponseModel? _depRes;
  int _depPage = 0;
  bool _depLoading = false;

  @override
  void initState() {
    super.initState();
    _load(0);
  }

  @override
  void dispose() {
    _numFilterCtrl.dispose();
    _titularCtrl.dispose();
    _clienteIdCtrl.dispose();
    _saldoMinCtrl.dispose();
    _saldoMaxCtrl.dispose();
    _depCuentaCtrl.dispose();
    _depBusquedaCtrl.dispose();
    _depMinCtrl.dispose();
    _depMaxCtrl.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _errorMsg = null;
    });
    try {
      final cliId = int.tryParse(_clienteIdCtrl.text.trim());
      final sMin = double.tryParse(_saldoMinCtrl.text.trim());
      final sMax = double.tryParse(_saldoMaxCtrl.text.trim());
      final res = await context.read<AdminApi>().searchAccounts(
            numeroCuenta: _numFilterCtrl.text,
            titular: _titularCtrl.text,
            clienteId: cliId,
            estatus: _estatusFiltro,
            saldoMin: sMin,
            saldoMax: sMax,
            ordenarPor: _ordenCuentas,
            page: page,
            size: 15,
          );
      if (!mounted) return;
      setState(() {
        _accounts = res.contenido;
        _page = res.paginaActual;
        _totalPages = res.totalPaginas;
        _totalElements = res.totalElementos;
      });
    } catch (e) {
      if (!mounted) return;
      final info = extractApiError(e);
      if (info.status == 404) {
        setState(() {
          _accounts = [];
          _totalPages = 0;
          _totalElements = 0;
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

  Future<void> _loadDeposits(int page) async {
    setState(() => _depLoading = true);
    try {
      final minVal = double.tryParse(_depMinCtrl.text.trim());
      final maxVal = double.tryParse(_depMaxCtrl.text.trim());
      final res = await context.read<AdminApi>().getGlobalDeposits({
        if (_depCuentaCtrl.text.trim().isNotEmpty)
          'numeroCuenta': _depCuentaCtrl.text.trim(),
        if (_depBusquedaCtrl.text.trim().isNotEmpty)
          'busqueda': _depBusquedaCtrl.text.trim(),
        'montoMin': ?minVal,
        'montoMax': ?maxVal,
        'ordenarPor': 'FECHA_DESC',
        'page': page,
        'size': 15,
      });
      if (!mounted) return;
      setState(() {
        _depRes = res;
        _depPage = res.pagina.paginaActual;
      });
    } catch (e) {
      if (mounted) {
        GpToast.danger(
          context,
          'Error al cargar depósitos',
          detail: extractApiError(e).message,
        );
      }
    } finally {
      if (mounted) setState(() => _depLoading = false);
    }
  }

  Future<void> _quickToggleStatus(CuentaModel account) async {
    final nextStatus = account.estatus == 'ACTIVA' ? 'BLOQUEADA' : 'ACTIVA';
    setState(() => _busyToggle = true);
    try {
      await context.read<AdminApi>().updateAccount(
            numeroCuenta: account.numeroCuenta,
            estatus: nextStatus,
          );
      if (!mounted) return;
      GpToast.success(context, 'Cuenta $nextStatus',
          detail: account.numeroCuenta);
      await _load(_page);
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'Error al cambiar estatus',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _busyToggle = false);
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
                  setModalState(
                    () => err = 'Ingresa un clienteId numérico válido.',
                  );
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
                final valErr =
                    GpValidators.validateDepositAmount(montoCtrl.text);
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
      text: GpValidators.formatThousandsInput(account.saldo.toStringAsFixed(2)),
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
      onRefresh: () => _tab == 0 ? _load(_page) : _loadDeposits(_depPage),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              const Icon(LucideIcons.wallet, color: GpColors.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cuentas y Depósitos',
                  style: TextStyle(
                    fontSize: 19,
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: GpButton(
                  label: 'Cuentas ($_totalElements)',
                  variant:
                      _tab == 0 ? GpButtonVariant.primary : GpButtonVariant.outline,
                  compact: true,
                  onPressed: () {
                    setState(() => _tab = 0);
                    _load(0);
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: GpButton(
                  label: 'Auditoría Depósitos',
                  variant:
                      _tab == 1 ? GpButtonVariant.primary : GpButtonVariant.outline,
                  compact: true,
                  onPressed: () {
                    setState(() => _tab = 1);
                    if (_depRes == null) _loadDeposits(0);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_tab == 0)
            ..._buildAccountsBody()
          else
            ..._buildDepositsBody(),
        ],
      ),
    );
  }

  List<Widget> _buildAccountsBody() {
    return [
      GpCard(
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _numFilterCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Número de cuenta (parcial)',
                      hintText: 'Ej. 5734...',
                      prefixIcon: Icon(LucideIcons.search, size: 18),
                    ),
                    onSubmitted: (_) => _load(0),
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
            if (_showFilters) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _titularCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Titular o correo'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _clienteIdCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration:
                          const InputDecoration(labelText: 'ID Cliente'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _estatusFiltro,
                      decoration: const InputDecoration(labelText: 'Estatus'),
                      items: [
                        const DropdownMenuItem(
                            value: 'TODOS', child: Text('Todos')),
                        ...GpValidators.estatusCuentaOptions.map(
                          (o) => DropdownMenuItem(
                              value: o.id, child: Text(o.label)),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _estatusFiltro = v);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _ordenCuentas,
                      decoration: const InputDecoration(labelText: 'Ordenar'),
                      items: const [
                        DropdownMenuItem(
                            value: 'RECIENTES', child: Text('Recientes')),
                        DropdownMenuItem(
                            value: 'SALDO_DESC', child: Text('Mayor saldo')),
                        DropdownMenuItem(
                            value: 'SALDO_ASC', child: Text('Menor saldo')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _ordenCuentas = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _saldoMinCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Saldo mín.'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _saldoMaxCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Saldo máx.'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: GpButton(
                    label: 'Buscar',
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
                    _numFilterCtrl.clear();
                    _titularCtrl.clear();
                    _clienteIdCtrl.clear();
                    _saldoMinCtrl.clear();
                    _saldoMaxCtrl.clear();
                    setState(() {
                      _estatusFiltro = 'TODOS';
                      _ordenCuentas = 'RECIENTES';
                    });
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
                            style:
                                TextStyle(fontSize: 12, color: context.gpMuted),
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
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GpButton(
                      label: 'Abonar',
                      compact: true,
                      icon: LucideIcons.arrowDownToLine,
                      onPressed: acc.estatus == 'ACTIVA'
                          ? () => _openDepositDialog(acc)
                          : null,
                    ),
                    GpButton(
                      label: 'Ajustar',
                      variant: GpButtonVariant.outline,
                      compact: true,
                      icon: LucideIcons.settings2,
                      onPressed: () => _openAdjustDialog(acc),
                    ),
                    GpButton(
                      label: acc.estatus == 'ACTIVA' ? 'Bloquear' : 'Activar',
                      variant: GpButtonVariant.outline,
                      compact: true,
                      icon: acc.estatus == 'ACTIVA'
                          ? LucideIcons.lock
                          : LucideIcons.unlock,
                      isLoading: _busyToggle,
                      onPressed: () => _quickToggleStatus(acc),
                    ),
                    GpButton(
                      label: 'Depósitos',
                      variant: GpButtonVariant.ghost,
                      compact: true,
                      onPressed: () {
                        _depCuentaCtrl.text = acc.numeroCuenta;
                        setState(() => _tab = 1);
                        _loadDeposits(0);
                      },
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
    ];
  }

  List<Widget> _buildDepositsBody() {
    final res = _depRes;
    final items = res?.pagina.contenido ?? [];
    final totalPages = res?.pagina.totalPaginas ?? 0;

    return [
      if (res != null)
        GpCard(
          backgroundColor: GpColors.darkSurface,
          borderColor: GpColors.darkBorder,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'TOTAL DEPOSITADO (FILTRO)',
                style: TextStyle(fontSize: 10.5, color: GpColors.darkMuted),
              ),
              const SizedBox(height: 4),
              Text(
                GpFormatters.currency(res.totalDepositado),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: GpColors.accent,
                ),
              ),
              Text(
                '${res.totalOperaciones} abonos · Promedio: ${GpFormatters.currency(res.promedioDeposito)}',
                style: const TextStyle(fontSize: 12, color: GpColors.darkMuted),
              ),
            ],
          ),
        ),
      const SizedBox(height: 10),
      GpCard(
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _depCuentaCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Cuenta'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _depBusquedaCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Folio o concepto'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _depMinCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Monto mín.'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _depMaxCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Monto máx.'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: GpButton(
                    label: 'Filtrar depósitos',
                    compact: true,
                    icon: LucideIcons.search,
                    onPressed: () => _loadDeposits(0),
                  ),
                ),
                const SizedBox(width: 8),
                GpButton(
                  label: 'Limpiar',
                  variant: GpButtonVariant.outline,
                  compact: true,
                  onPressed: () {
                    _depCuentaCtrl.clear();
                    _depBusquedaCtrl.clear();
                    _depMinCtrl.clear();
                    _depMaxCtrl.clear();
                    _loadDeposits(0);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (_depLoading)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: GpLoadingView(message: 'Cargando depósitos...'),
        )
      else if (items.isEmpty)
        const GpEmptyState(
          icon: LucideIcons.arrowDownToLine,
          title: 'Sin depósitos',
          description: 'No hay abonos registrados con estos filtros.',
        )
      else ...[
        for (final dep in items) ...[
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
                            dep.folio,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.w800,
                              color: context.gpForeground,
                            ),
                          ),
                          Text(
                            'Cta ${dep.numeroCuenta} · ${dep.nombreTitular ?? dep.correoTitular ?? ''}',
                            style:
                                TextStyle(fontSize: 12, color: context.gpMuted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '+${GpFormatters.currency(dep.monto)}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: GpColors.success,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${dep.concepto ?? GpFormatters.depositOriginLabel(dep.origen)} · ${GpFormatters.dateTime(dep.fechaDeposito)}',
                  style: TextStyle(fontSize: 11.5, color: context.gpMuted),
                ),
                const SizedBox(height: 8),
                GpButton(
                  label: 'Compartir comprobante PDF',
                  variant: GpButtonVariant.outline,
                  compact: true,
                  fullWidth: true,
                  icon: LucideIcons.fileDown,
                  onPressed: () async {
                    final file = await ReceiptPdfService.shareDepositPdf(dep);
                    if (mounted) {
                      GpToast.success(context, 'PDF generado', detail: file);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (totalPages > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              GpButton(
                label: 'Anterior',
                variant: GpButtonVariant.outline,
                compact: true,
                onPressed: _depPage > 0 ? () => _loadDeposits(_depPage - 1) : null,
              ),
              Text(
                'Página ${_depPage + 1} de $totalPages',
                style: TextStyle(fontSize: 12.5, color: context.gpMuted),
              ),
              GpButton(
                label: 'Siguiente',
                variant: GpButtonVariant.outline,
                compact: true,
                onPressed: _depPage + 1 < totalPages
                    ? () => _loadDeposits(_depPage + 1)
                    : null,
              ),
            ],
          ),
      ],
    ];
  }
}

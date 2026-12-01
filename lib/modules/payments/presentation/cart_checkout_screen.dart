import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../core/cart/cart_provider.dart';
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
import '../../../shared/widgets/gp_confirm_dialog.dart';
import '../../../shared/widgets/gp_empty_state.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_otp_input.dart';
import '../../../shared/widgets/gp_service_logo.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../../accounts/data/accounts_api.dart';
import '../data/payments_api.dart';

class CartCheckoutScreen extends StatefulWidget {
  const CartCheckoutScreen({super.key});

  @override
  State<CartCheckoutScreen> createState() => _CartCheckoutScreenState();
}

class _CartCheckoutScreenState extends State<CartCheckoutScreen> {
  final _otpCtrl = TextEditingController();
  final Map<String, TextEditingController> _telCtrls = {};
  final Map<String, TextEditingController> _refCtrls = {};
  final Map<String, TextEditingController> _montoCtrls = {};
  Map<String, Map<String, String>> _itemErrors = {};

  List<CuentaModel> _cuentas = [];
  String _selectedAccount = '';
  bool _loadingAccounts = true;
  bool _submitting = false;
  String? _pinError;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  @override
  void dispose() {
    _otpCtrl.dispose();
    for (final c in _telCtrls.values) {
      c.dispose();
    }
    for (final c in _refCtrls.values) {
      c.dispose();
    }
    for (final c in _montoCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadAccounts() async {
    setState(() => _loadingAccounts = true);
    try {
      final list = await context.read<AccountsApi>().getMyAccounts();
      final activas = list.where((c) => c.estatus == 'ACTIVA').toList();
      if (!mounted) return;
      setState(() {
        _cuentas = activas;
        if (activas.isNotEmpty &&
            !activas.any((c) => c.numeroCuenta == _selectedAccount)) {
          _selectedAccount = activas.first.numeroCuenta;
        }
      });
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'No se pudieron cargar tus cuentas',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _loadingAccounts = false);
    }
  }

  TextEditingController _ctrlFor(
      Map<String, TextEditingController> map, String key, String value) {
    final c = map.putIfAbsent(key, () => TextEditingController(text: value));
    if (c.text != value && value.isNotEmpty && c.text.isEmpty) {
      c.text = value;
    }
    return c;
  }

  String _resolveTipoOperacion(CatProductModel p) {
    if (p.tipoOperacionSugerido == 'COMPRA_PIN' ||
        p.tipoOperacionSugerido == 'GIFTCARD') {
      return 'GIFTCARD';
    }
    if (p.tipoOperacionSugerido == 'PAGO_SERVICIO') {
      return 'PAGO_SERVICIO';
    }
    return 'RECARGA';
  }

  Future<void> _executePay(CartProvider cart) async {
    final selected = cart.selectedItems;
    if (_selectedAccount.isEmpty) {
      GpToast.warning(context, 'Selecciona una cuenta origen');
      return;
    }
    if (selected.isEmpty) {
      GpToast.warning(context, 'Selecciona al menos un producto del carrito');
      return;
    }
    if (cart.selectedUnitsCount > 25) {
      GpToast.warning(context, 'Máximo 25 unidades por operación');
      return;
    }

    final nextErrors = <String, Map<String, String>>{};
    for (final item in selected) {
      final errs = GpValidators.validatePaymentInput(
        numeroCuenta: _selectedAccount,
        tipoOperacion: _resolveTipoOperacion(item.product),
        esMontoVariable: item.product.isVariableAmount,
        precioCatalogo: item.product.precio ?? 0,
        montoIngresado: item.montoVariable,
        telefono: item.telefono,
        referencia: item.referencia,
      );
      if (errs.isNotEmpty) {
        nextErrors[item.product.idProducto] = errs;
      }
    }
    setState(() => _itemErrors = nextErrors);
    if (nextErrors.isNotEmpty) {
      GpToast.warning(context, 'Completa los datos requeridos');
      return;
    }

    final otpErr = GpValidators.validateOtp6(
      _otpCtrl.text,
      label: 'código de Google Authenticator',
    );
    setState(() => _pinError = otpErr);
    if (otpErr != null) return;

    final confirm = await showGpConfirmDialog(
      context: context,
      title: 'Confirmar pago',
      description:
          'Se procesarán ${cart.selectedUnitsCount} unidad(es) por ${GpFormatters.currency(cart.selectedTotal)} desde la cuenta $_selectedAccount.',
      confirmLabel: 'Autorizar y pagar',
    );
    if (!confirm || !mounted) return;

    setState(() => _submitting = true);
    try {
      final result = await context.read<PaymentsApi>().processCart(
            numeroCuenta: _selectedAccount,
            pin: _otpCtrl.text.trim(),
            items: selected.map((item) {
              final tipo = _resolveTipoOperacion(item.product);
              return <String, dynamic>{
                'idServicio': item.product.idServicio,
                'idProducto': item.product.idProducto,
                'precio':
                    double.parse(CartProvider.getUnitPrice(item).toStringAsFixed(2)),
                'bandera': tipo == 'RECARGA',
                if (item.telefono.trim().isNotEmpty)
                  'telefono': item.telefono.trim(),
                if (item.referencia.trim().isNotEmpty)
                  'referencia': item.referencia.trim(),
                'cantidad': CartProvider.supportsMultipleQuantity(item.product)
                    ? item.quantity
                    : 1,
              };
            }).toList(),
          );
      if (!mounted) return;
      _otpCtrl.clear();
      await cart.refreshCart();
      await _loadAccounts();
      if (!mounted) return;
      await context.read<AuthProvider>().refreshSession();
      if (!mounted) return;
      _showOutcomeModal(result);
    } catch (e) {
      if (!mounted) return;
      _otpCtrl.clear();
      GpToast.danger(context, 'Pago no completado',
          detail: extractApiError(e).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showOutcomeModal(ResultadoCarritoPagoModel result) {
    final session = context.read<AuthProvider>().session;
    final allOk = result.totalRechazados == 0 && result.totalPendientes == 0;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              allOk ? LucideIcons.circleCheck : LucideIcons.shieldAlert,
              color: allOk ? GpColors.success : GpColors.warning,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                allOk
                    ? 'Transacción aprobada'
                    : (result.totalExitosos == 0
                        ? 'Transacción rechazada'
                        : 'Resultado de tu compra'),
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: ctx.gpForeground,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Cobrado: ${GpFormatters.currency(result.montoCobrado)} · Reembolsado: ${GpFormatters.currency(result.montoReembolsado)}\nNuevo saldo: ${GpFormatters.currency(result.nuevoSaldoCuenta)}',
                  style: TextStyle(fontSize: 12.5, color: ctx.gpMuted),
                ),
                const SizedBox(height: 12),
                ...result.resultados.map(
                  (u) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GpCard(
                      padding: const EdgeInsets.all(10),
                      backgroundColor: ctx.gpSurfaceSecondary,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${u.nombreServicio} · ${u.nombreProducto}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: ctx.gpForeground,
                                  ),
                                ),
                              ),
                              GpStatusBadge(status: u.estado),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(u.mensaje,
                              style: TextStyle(
                                  fontSize: 11.5, color: ctx.gpMuted)),
                          if (u.pinGiftCard != null &&
                              u.pinGiftCard!.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            SelectableText(
                              'PIN: ${u.pinGiftCard!}',
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w800,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                          if (u.leyendaProducto != null &&
                              u.leyendaProducto!.trim().isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: GpColors.accent.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: GpColors.accent.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Text(
                                'Leyenda: ${u.leyendaProducto!.trim()}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: ctx.gpForeground,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: GpButton(
                              label: 'PDF',
                              icon: LucideIcons.fileDown,
                              variant: GpButtonVariant.outline,
                              compact: true,
                              onPressed: () {
                                final tx = ComprobantePagoModel(
                                  transaccionId: 0,
                                  numeroCuenta: result.numeroCuenta,
                                  idProducto: u.idProducto,
                                  nombreProducto: u.nombreProducto,
                                  idServicio: '',
                                  nombreServicio: u.nombreServicio,
                                  numAutorizacion: u.numAutorizacion,
                                  upc: u.upc ?? '',
                                  bandera: false,
                                  pinGiftCard: u.pinGiftCard,
                                  monto: u.monto,
                                  nuevoSaldoCuenta: result.nuevoSaldoCuenta,
                                  codigoRespuesta: u.estado,
                                  mensajeRespuesta: u.mensaje,
                                  estadoTransaccion: u.estado,
                                  fechaTransaccion:
                                      DateTime.now().toIso8601String(),
                                  nombreTitular: session?.nombreCliente,
                                  correoTitular: session?.correo,
                                  leyendaProducto: u.leyendaProducto,
                                );
                                ReceiptPdfService.shareTransactionPdf(tx);
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          if (result.totalExitosos > 0)
            GpButton(
              label: 'Ver historial',
              variant: GpButtonVariant.outline,
              compact: true,
              onPressed: () {
                Navigator.of(ctx).pop();
                context.go('/historial');
              },
            ),
          GpButton(
            label: 'Entendido',
            compact: true,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    if (_loadingAccounts && _cuentas.isEmpty) {
      return const GpLoadingView(message: 'Preparando tu carrito...');
    }

    CuentaModel? cuentaObj;
    for (final c in _cuentas) {
      if (c.numeroCuenta == _selectedAccount) cuentaObj = c;
    }
    final saldoInsuficiente =
        cuentaObj != null && cuentaObj.saldo < cart.selectedTotal;
    final allSelected =
        cart.items.isNotEmpty && cart.selectedItems.length == cart.items.length;
    final anySelected = cart.selectedItems.isNotEmpty;

    return RefreshIndicator(
      onRefresh: () async {
        await cart.refreshCart();
        await _loadAccounts();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Carrito y pagos',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: context.gpForeground,
                ),
              ),
              GpButton(
                label: 'Agregar más',
                variant: GpButtonVariant.outline,
                compact: true,
                icon: LucideIcons.plus,
                onPressed: () => context.go('/catalogo'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (cart.items.isEmpty)
            GpEmptyState(
              icon: LucideIcons.shoppingCart,
              title: 'Tu carrito está vacío',
              description:
                  'Explora el catálogo para agregar recargas, tarjetas de regalo o servicios.',
              action: GpButton(
                label: 'Explorar catálogo',
                onPressed: () => context.go('/catalogo'),
              ),
            )
          else ...[
            GpCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      tristate: true,
                      value: allSelected
                          ? true
                          : (anySelected ? null : false),
                      title: Text(
                        'Seleccionar todos (${cart.selectedItems.length} de ${cart.items.length})',
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                      onChanged: (val) => cart.toggleSelectAll(val ?? !allSelected),
                    ),
                  ),
                  TextButton.icon(
                    icon: const Icon(LucideIcons.trash2,
                        size: 16, color: GpColors.danger),
                    label: const Text('Vaciar',
                        style: TextStyle(color: GpColors.danger, fontSize: 12)),
                    onPressed: () => cart.clearCart(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ...cart.items.map((item) => _buildCartItemCard(context, cart, item)),
            const SizedBox(height: 10),
            GpCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Resumen de compra',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: context.gpForeground,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedAccount.isNotEmpty
                        ? _selectedAccount
                        : null,
                    decoration: const InputDecoration(
                        labelText: 'Cuenta origen del pago *'),
                    items: _cuentas
                        .map((c) => DropdownMenuItem(
                              value: c.numeroCuenta,
                              child: Text(
                                '${c.numeroCuenta} (${GpFormatters.currency(c.saldo)})',
                              ),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedAccount = v ?? ''),
                  ),
                  if (saldoInsuficiente) ...[
                    const SizedBox(height: 10),
                    const GpAlert(
                      type: GpAlertType.warning,
                      message:
                          'Saldo insuficiente para los productos seleccionados.',
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.gpSurfaceSecondary,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: context.gpBorder),
                    ),
                    child: Column(
                      children: [
                        _summaryRow('Productos seleccionados',
                            '${cart.selectedItems.length}'),
                        _summaryRow('Total de unidades',
                            '${cart.selectedUnitsCount}'),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Total a pagar',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: context.gpForeground,
                              ),
                            ),
                            Text(
                              GpFormatters.currency(cart.selectedTotal),
                              style: TextStyle(
                                fontSize: 18,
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
                  const SizedBox(height: 16),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(LucideIcons.shieldCheck,
                          size: 16, color: GpColors.accent),
                      SizedBox(width: 6),
                      Text(
                        'Google Authenticator (6 dígitos)',
                        style: TextStyle(
                            fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: GpOtpInput(
                      controller: _otpCtrl,
                      errorText: _pinError,
                      onChanged: (_) => setState(() => _pinError = null),
                    ),
                  ),
                  const SizedBox(height: 16),
                  GpButton(
                    label:
                        'Autorizar y pagar (${GpFormatters.currency(cart.selectedTotal)})',
                    fullWidth: true,
                    isLoading: _submitting,
                    onPressed: (_submitting ||
                            _cuentas.isEmpty ||
                            cart.selectedItems.isEmpty ||
                            saldoInsuficiente)
                        ? null
                        : () => _executePay(cart),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCartItemCard(
      BuildContext context, CartProvider cart, CartItemLocal item) {
    final p = item.product;
    final tipo = _resolveTipoOperacion(p);
    final allowMulti = CartProvider.supportsMultipleQuantity(p);
    final displayQty = allowMulti ? item.quantity : 1;
    final unitPrice = CartProvider.getUnitPrice(item);
    final errs = _itemErrors[p.idProducto] ?? {};

    final telCtrl = _ctrlFor(_telCtrls, p.idProducto, item.telefono);
    final refCtrl = _ctrlFor(_refCtrls, p.idProducto, item.referencia);
    final montoCtrl = _ctrlFor(_montoCtrls, p.idProducto, item.montoVariable);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: item.selected ? 1.0 : 0.65,
        child: GpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Checkbox(
                    value: item.selected,
                    activeColor: GpColors.accent,
                    checkColor: GpColors.accentForeground,
                    onChanged: (_) => cart.toggleSelect(p.idProducto),
                  ),
                  GpServiceLogo(url: p.imagenUrl, alt: p.servicio, size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.servicio.toUpperCase(),
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: context.gpMuted)),
                        Text(p.producto,
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: context.gpForeground)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(LucideIcons.trash2,
                        size: 18, color: GpColors.danger),
                    onPressed: () => cart.removeItem(p.idProducto),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: context.gpSurfaceSecondary,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.gpBorder),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (allowMulti)
                      Row(
                        children: [
                          Text('Cantidad: ',
                              style: TextStyle(
                                  fontSize: 12, color: context.gpMuted)),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(LucideIcons.minus, size: 15),
                            onPressed: () => cart.decrementItem(p.idProducto),
                          ),
                          Text('$displayQty',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(LucideIcons.plus, size: 15),
                            onPressed: displayQty >= 10
                                ? null
                                : () => cart.incrementItem(p.idProducto),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Text('1 unidad',
                              style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.gpForeground)),
                          const SizedBox(width: 6),
                          Text('· 1 por operación',
                              style: TextStyle(
                                  fontSize: 11, color: context.gpMuted)),
                        ],
                      ),
                    Text(
                      GpFormatters.currency(unitPrice * displayQty),
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: context.isDark
                            ? GpColors.accent
                            : context.gpForeground,
                      ),
                    ),
                  ],
                ),
              ),
              if (item.selected) ...[
                if (tipo == 'RECARGA') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: telCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    onChanged: (v) {
                      cart.updateItemFields(p.idProducto, telefono: v);
                      if (errs.containsKey('telefono')) {
                        setState(() => errs.remove('telefono'));
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Número telefónico a recargar (10 dígitos) *',
                      hintText: '5512345678',
                      errorText: errs['telefono'],
                    ),
                  ),
                ],
                if (tipo == 'PAGO_SERVICIO') ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: refCtrl,
                    onChanged: (v) {
                      cart.updateItemFields(p.idProducto, referencia: v);
                      if (errs.containsKey('referencia')) {
                        setState(() => errs.remove('referencia'));
                      }
                    },
                    decoration: InputDecoration(
                      labelText:
                          '${p.etiquetaReferencia ?? 'Referencia o número de recibo'} *',
                      errorText: errs['referencia'],
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: telCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    onChanged: (v) {
                      cart.updateItemFields(p.idProducto, telefono: v);
                      if (errs.containsKey('telefono')) {
                        setState(() => errs.remove('telefono'));
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Teléfono de contacto (opcional)',
                      errorText: errs['telefono'],
                    ),
                  ),
                  if (p.imagenAyudaUrl != null &&
                      p.imagenAyudaUrl!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: const Text('Ver guía visual de referencia',
                          style: TextStyle(
                              fontSize: 12.5, fontWeight: FontWeight.w600)),
                      children: [
                        Image.network(
                          p.imagenAyudaUrl!,
                          height: 160,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ],
                ],
                if (p.isVariableAmount) ...[
                  const SizedBox(height: 10),
                  TextField(
                    controller: montoCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (v) {
                      cart.updateItemFields(p.idProducto, montoVariable: v);
                      if (errs.containsKey('monto')) {
                        setState(() => errs.remove('monto'));
                      }
                    },
                    decoration: InputDecoration(
                      labelText: 'Monto a pagar (MXN) *',
                      prefixText: '\$ ',
                      errorText: errs['monto'],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12.5, color: context.gpMuted)),
          Text(value,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: context.gpForeground)),
        ],
      ),
    );
  }
}

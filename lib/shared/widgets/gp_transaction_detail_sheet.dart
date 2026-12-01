import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../core/theme/gp_colors.dart';
import '../../core/theme/gp_theme.dart';
import '../models/api_models.dart';
import '../utils/formatters.dart';
import '../utils/receipt_pdf_service.dart';
import 'gp_alert.dart';
import 'gp_badge.dart';
import 'gp_button.dart';
import 'gp_card.dart';
import 'gp_toast.dart';

Future<void> showTransactionDetailSheet(
  BuildContext context,
  ComprobantePagoModel tx, {
  Future<void> Function()? onConciliate,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _TransactionDetailContent(
      tx: tx,
      onConciliate: onConciliate,
    ),
  );
}

class _TransactionDetailContent extends StatefulWidget {
  final ComprobantePagoModel tx;
  final Future<void> Function()? onConciliate;

  const _TransactionDetailContent({
    required this.tx,
    this.onConciliate,
  });

  @override
  State<_TransactionDetailContent> createState() =>
      _TransactionDetailContentState();
}

class _TransactionDetailContentState extends State<_TransactionDetailContent> {
  bool _exporting = false;
  bool _conciliating = false;

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (context, controller) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        child: ListView(
          controller: controller,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: context.gpBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (tx.nombreServicio ?? 'Servicio GestoPago').toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: context.gpMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        tx.nombreProducto ?? 'Producto #${tx.idProducto}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: context.gpForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                GpStatusBadge(status: tx.estadoTransaccion),
              ],
            ),
            const SizedBox(height: 14),
            GpCard(
              backgroundColor: context.gpSurfaceSecondary,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Importe de operación',
                    style: TextStyle(fontSize: 13, color: context.gpMuted),
                  ),
                  Text(
                    GpFormatters.currency(tx.monto),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: context.isDark
                          ? GpColors.accent
                          : context.gpForeground,
                    ),
                  ),
                ],
              ),
            ),
            if (tx.pinGiftCard != null && tx.pinGiftCard!.isNotEmpty) ...[
              const SizedBox(height: 12),
              GpCard(
                backgroundColor: GpColors.accent.withValues(alpha: 0.16),
                borderColor: GpColors.accent,
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'PIN / CÓDIGO DE ACTIVACIÓN',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            tx.pinGiftCard!,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(LucideIcons.copy, size: 18),
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: tx.pinGiftCard!));
                        GpToast.success(context, 'PIN copiado al portapapeles');
                      },
                    ),
                  ],
                ),
              ),
            ],
            if (tx.estadoTransaccion == 'RECHAZADA') ...[
              const SizedBox(height: 12),
              GpAlert(
                type: GpAlertType.danger,
                title: 'Operación rechazada (saldo reembolsado)',
                message: tx.mensajeRespuesta ??
                    'El proveedor rechazó la operación y tu saldo fue reembolsado.',
              ),
            ] else if (tx.estadoTransaccion == 'PENDIENTE_CONCILIACION') ...[
              const SizedBox(height: 12),
              GpAlert(
                type: GpAlertType.warning,
                title: 'Pendiente de conciliación',
                message: tx.mensajeRespuesta ??
                    'El proveedor tardó en responder. Puedes conciliar para confirmar su estado final.',
              ),
            ],
            const SizedBox(height: 14),
            GpCard(
              child: Column(
                children: [
                  _detailRow(context, 'Folio UPC', tx.upc),
                  if (tx.numAutorizacion != null &&
                      tx.numAutorizacion!.isNotEmpty)
                    _detailRow(context, 'Autorización', tx.numAutorizacion!),
                  if (tx.idTxProveedor != null && tx.idTxProveedor!.isNotEmpty)
                    _detailRow(context, 'ID Proveedor', tx.idTxProveedor!),
                  _detailRow(context, 'Cuenta cargo', tx.numeroCuenta),
                  if (tx.telefono != null && tx.telefono!.isNotEmpty)
                    _detailRow(context, 'Teléfono', tx.telefono!),
                  if (tx.referencia != null && tx.referencia!.isNotEmpty)
                    _detailRow(context, 'Referencia', tx.referencia!),
                  if (tx.codigoRespuesta != null &&
                      tx.codigoRespuesta!.isNotEmpty)
                    _detailRow(context, 'Código respuesta', tx.codigoRespuesta!),
                  _detailRow(
                    context,
                    'Fecha y hora',
                    GpFormatters.dateTime(tx.fechaTransaccion),
                    isLast: true,
                  ),
                ],
              ),
            ),
            if (tx.leyendaProducto != null &&
                tx.leyendaProducto!.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: GpColors.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: GpColors.accent.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LEYENDA E INSTRUCCIONES DEL PRODUCTO',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: context.gpForeground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tx.leyendaProducto!.trim(),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: context.gpForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (tx.estadoTransaccion == 'PENDIENTE_CONCILIACION' &&
                widget.onConciliate != null) ...[
              GpButton(
                label: 'Conciliar operación ahora',
                icon: LucideIcons.refreshCw,
                fullWidth: true,
                isLoading: _conciliating,
                onPressed: () async {
                  setState(() => _conciliating = true);
                  try {
                    await widget.onConciliate!();
                    if (context.mounted) Navigator.of(context).pop();
                  } finally {
                    if (mounted) setState(() => _conciliating = false);
                  }
                },
              ),
              const SizedBox(height: 10),
            ],
            GpButton(
              label: 'Descargar / compartir comprobante PDF',
              variant: GpButtonVariant.outline,
              icon: LucideIcons.fileDown,
              fullWidth: true,
              isLoading: _exporting,
              onPressed: () async {
                setState(() => _exporting = true);
                try {
                  await ReceiptPdfService.shareTransactionPdf(tx);
                } finally {
                  if (mounted) setState(() => _exporting = false);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(
    BuildContext context,
    String label,
    String value, {
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(bottom: BorderSide(color: context.gpBorder, width: 0.6)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12.5, color: context.gpMuted)),
          const SizedBox(width: 12),
          Flexible(
            child: SelectableText(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: context.gpForeground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

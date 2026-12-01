import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/api_models.dart';
import 'formatters.dart';

class ReceiptPdfService {
  ReceiptPdfService._();

  static const _charcoal = PdfColor.fromInt(0xFF2B2D31);
  static const _gold = PdfColor.fromInt(0xFFFFC93C);
  static const _border = PdfColor.fromInt(0xFFD9DADC);
  static const _muted = PdfColor.fromInt(0xFF5C6068);
  static const _softBg = PdfColor.fromInt(0xFFF8F9FA);

  static String _sanitize(String? raw, String fallback) {
    final clean = (raw ?? '')
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return clean.isEmpty ? fallback : clean;
  }

  static Future<Uint8List> buildTransactionPdf(ComprobantePagoModel tx) async {
    final doc = pw.Document();
    final estadoColor = _estadoTextColor(tx.estadoTransaccion);
    final estadoBg = _estadoBgColor(tx.estadoTransaccion);
    final estadoLabel = _estadoLabel(tx.estadoTransaccion);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(28),
        footer: (_) => _buildFooter(),
        build: (context) => [
          _buildHeader(
            subtitle: 'Comprobante Digital de Operación',
            folioLabel: 'FOLIO UPC: ${tx.upc.isEmpty ? 'PENDIENTE' : tx.upc}',
            dateLabel: GpFormatters.dateTime(tx.fechaTransaccion),
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
              color: _softBg,
              border: pw.Border.all(color: _border),
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        (tx.nombreServicio ?? 'SERVICIO GESTOPAGO')
                            .toUpperCase(),
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: _muted,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        tx.nombreProducto ?? 'Producto #${tx.idProducto}',
                        style: pw.TextStyle(
                          fontSize: 15,
                          fontWeight: pw.FontWeight.bold,
                          color: _charcoal,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        tx.bandera
                            ? 'Recarga telefónica'
                            : 'Pago de servicio / Gift Card',
                        style: const pw.TextStyle(fontSize: 9, color: _muted),
                      ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      GpFormatters.currency(tx.monto),
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: _charcoal,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: pw.BoxDecoration(
                        color: estadoBg,
                        borderRadius: pw.BorderRadius.circular(6),
                        border: pw.Border.all(color: estadoColor),
                      ),
                      child: pw.Text(
                        estadoLabel,
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                          color: estadoColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (tx.pinGiftCard != null && tx.pinGiftCard!.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFFFFBEB),
                border: pw.Border.all(color: _gold),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'CÓDIGO / PIN DE ACTIVACIÓN (GIFT CARD)',
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                      color: const PdfColor.fromInt(0xFF92400E),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    tx.pinGiftCard!,
                    style: pw.TextStyle(
                      fontSize: 13,
                      font: pw.Font.courierBold(),
                      color: _charcoal,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (tx.estadoTransaccion == 'RECHAZADA') ...[
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFFEF2F2),
                border: pw.Border.all(color: const PdfColor.fromInt(0xFFFCA5A5)),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'MOTIVO DEL RECHAZO Y REEMBOLSO',
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                      color: const PdfColor.fromInt(0xFFB91C1C),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    tx.mensajeRespuesta ??
                        'La operación fue declinada por el proveedor.',
                    style: const pw.TextStyle(fontSize: 9.5, color: _charcoal),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'El importe retenido fue reembolsado automáticamente a tu cuenta.',
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                      color: const PdfColor.fromInt(0xFF047857),
                    ),
                  ),
                ],
              ),
            ),
          ],
          pw.SizedBox(height: 14),
          _buildTable([
            if (tx.nombreTitular != null && tx.nombreTitular!.isNotEmpty)
              ['Titular', tx.nombreTitular!],
            if (tx.correoTitular != null && tx.correoTitular!.isNotEmpty)
              ['Correo titular', tx.correoTitular!],
            ['Cuenta origen', tx.numeroCuenta],
            ['Folio UPC', tx.upc.isEmpty ? 'N/A' : tx.upc],
            if (tx.numAutorizacion != null && tx.numAutorizacion!.isNotEmpty)
              ['Autorización', tx.numAutorizacion!],
            if (tx.idTxProveedor != null && tx.idTxProveedor!.isNotEmpty)
              ['ID Transacción Proveedor', tx.idTxProveedor!],
            if (tx.telefono != null && tx.telefono!.isNotEmpty)
              ['Teléfono', tx.telefono!],
            if (tx.referencia != null && tx.referencia!.isNotEmpty)
              ['Referencia', tx.referencia!],
            if (tx.codigoRespuesta != null && tx.codigoRespuesta!.isNotEmpty)
              ['Código respuesta', tx.codigoRespuesta!],
            if (tx.nuevoSaldoCuenta != null)
              ['Saldo posterior', GpFormatters.currency(tx.nuevoSaldoCuenta)],
            ['Fecha y hora', GpFormatters.dateTime(tx.fechaTransaccion)],
          ]),
          if (tx.leyendaProducto != null &&
              tx.leyendaProducto!.trim().isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: const PdfColor.fromInt(0xFFFFFBEB),
                border: pw.Border.all(color: _gold),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'LEYENDA E INSTRUCCIONES DEL PRODUCTO',
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                      color: const PdfColor.fromInt(0xFF92400E),
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    tx.leyendaProducto!.trim(),
                    style: const pw.TextStyle(fontSize: 9, color: _charcoal),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
    return doc.save();
  }

  static Future<Uint8List> buildDepositPdf(DepositoCuentaModel dep) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            _buildHeader(
              subtitle: 'Comprobante Digital de Depósito / Abono a Cuenta',
              folioLabel: 'FOLIO: ${dep.folio}',
              dateLabel: GpFormatters.dateTime(dep.fechaDeposito),
            ),
            pw.SizedBox(height: 16),
            pw.Container(
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: _softBg,
                border: pw.Border.all(color: _border),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'ABONO A CUENTA',
                        style: pw.TextStyle(
                          fontSize: 8.5,
                          fontWeight: pw.FontWeight.bold,
                          color: _muted,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        GpFormatters.depositOriginLabel(dep.origen),
                        style: pw.TextStyle(
                          fontSize: 15,
                          fontWeight: pw.FontWeight.bold,
                          color: _charcoal,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        'Cuenta ${dep.numeroCuenta}',
                        style: const pw.TextStyle(fontSize: 9.5, color: _muted),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        '+${GpFormatters.currency(dep.monto)}',
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                          color: const PdfColor.fromInt(0xFF047857),
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: pw.BoxDecoration(
                          color: const PdfColor.fromInt(0xFFECFDF5),
                          border: pw.Border.all(
                              color: const PdfColor.fromInt(0xFF6EE7B7)),
                          borderRadius: pw.BorderRadius.circular(6),
                        ),
                        child: pw.Text(
                          'APLICADO',
                          style: pw.TextStyle(
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold,
                            color: const PdfColor.fromInt(0xFF047857),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 14),
            _buildTable([
              ['Folio de operación', dep.folio],
              if (dep.nombreTitular != null && dep.nombreTitular!.isNotEmpty)
                ['Titular', dep.nombreTitular!],
              if (dep.correoTitular != null && dep.correoTitular!.isNotEmpty)
                ['Correo titular', dep.correoTitular!],
              ['Cuenta abonada', dep.numeroCuenta],
              ['Saldo anterior', GpFormatters.currency(dep.saldoAnterior)],
              ['Monto abonado', GpFormatters.currency(dep.monto)],
              ['Saldo nuevo', GpFormatters.currency(dep.saldoNuevo)],
              ['Concepto', dep.concepto?.isNotEmpty == true ? dep.concepto! : 'Ingreso de saldo a cuenta'],
              ['Origen', GpFormatters.depositOriginLabel(dep.origen)],
              if (dep.realizadoPor != null && dep.realizadoPor!.isNotEmpty)
                ['Realizado por', dep.realizadoPor!],
              ['Fecha y hora', GpFormatters.dateTime(dep.fechaDeposito)],
            ]),
            pw.Spacer(),
            _buildFooter(),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static Future<String> shareTransactionPdf(ComprobantePagoModel tx) async {
    final bytes = await buildTransactionPdf(tx);
    final name =
        'Comprobante_GestoPago_${_sanitize(tx.upc, 'TX_${tx.transaccionId}')}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: name);
    return name;
  }

  static Future<String> shareDepositPdf(DepositoCuentaModel dep) async {
    final bytes = await buildDepositPdf(dep);
    final name = 'Deposito_GestoPago_${_sanitize(dep.folio, 'DEP_${dep.id}')}.pdf';
    await Printing.sharePdf(bytes: bytes, filename: name);
    return name;
  }

  static pw.Widget _buildHeader({
    required String subtitle,
    required String folioLabel,
    required String dateLabel,
  }) {
    return pw.Column(
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          color: _charcoal,
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                children: [
                  pw.Container(
                    width: 28,
                    height: 28,
                    alignment: pw.Alignment.center,
                    decoration: pw.BoxDecoration(
                      color: _gold,
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Text(
                      'GP',
                      style: pw.TextStyle(
                        color: _charcoal,
                        fontWeight: pw.FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'GestoPago',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        subtitle,
                        style: const pw.TextStyle(
                          color: _border,
                          fontSize: 8.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    folioLabel,
                    style: pw.TextStyle(
                      color: _gold,
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    dateLabel,
                    style: const pw.TextStyle(color: _border, fontSize: 8.5),
                  ),
                ],
              ),
            ],
          ),
        ),
        pw.Container(height: 3, color: _gold),
      ],
    );
  }

  static pw.Widget _buildTable(List<List<String>> rows) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _border),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Table(
        border: pw.TableBorder.symmetric(
          inside: const pw.BorderSide(color: _border, width: 0.6),
        ),
        columnWidths: {
          0: const pw.FlexColumnWidth(2),
          1: const pw.FlexColumnWidth(3),
        },
        children: rows
            .map(
              (r) => pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10, vertical: 7),
                    child: pw.Text(
                      r[0],
                      style: const pw.TextStyle(fontSize: 9, color: _muted),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(
                        horizontal: 10, vertical: 7),
                    child: pw.Text(
                      r[1],
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: _charcoal,
                      ),
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }

  static pw.Widget _buildFooter() {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _border)),
      ),
      child: pw.Text(
        'Documento generado por GestoPago Móvil · Conserva este comprobante para cualquier aclaración.',
        textAlign: pw.TextAlign.center,
        style: const pw.TextStyle(fontSize: 8, color: _muted),
      ),
    );
  }

  static PdfColor _estadoTextColor(String estado) {
    switch (estado) {
      case 'EXITOSA':
        return const PdfColor.fromInt(0xFF047857);
      case 'RECHAZADA':
        return const PdfColor.fromInt(0xFFB91C1C);
      case 'PENDIENTE_CONCILIACION':
        return const PdfColor.fromInt(0xFFB45309);
      default:
        return _charcoal;
    }
  }

  static PdfColor _estadoBgColor(String estado) {
    switch (estado) {
      case 'EXITOSA':
        return const PdfColor.fromInt(0xFFECFDF5);
      case 'RECHAZADA':
        return const PdfColor.fromInt(0xFFFEF2F2);
      case 'PENDIENTE_CONCILIACION':
        return const PdfColor.fromInt(0xFFFFFBEB);
      default:
        return _softBg;
    }
  }

  static String _estadoLabel(String estado) {
    switch (estado) {
      case 'EXITOSA':
        return 'APROBADA';
      case 'RECHAZADA':
        return 'RECHAZADA (REEMBOLSADA)';
      case 'PENDIENTE_CONCILIACION':
        return 'PENDIENTE DE CONCILIACIÓN';
      default:
        return estado;
    }
  }
}

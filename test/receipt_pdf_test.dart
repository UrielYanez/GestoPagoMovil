import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gesto_pago_movil/shared/models/api_models.dart';
import 'package:gesto_pago_movil/shared/utils/receipt_pdf_service.dart';

void main() {
  test('ReceiptPdfService genera PDF válido incluyendo leyenda de producto', () async {
    const tx = ComprobantePagoModel(
      transaccionId: 25,
      numeroCuenta: '5734100099',
      idProducto: '501',
      nombreProducto: 'Xbox Game Pass \$300',
      idServicio: '201',
      nombreServicio: 'Xbox',
      idTxProveedor: '998811',
      numAutorizacion: 'AUT-777',
      upc: 'UPC20261130001',
      bandera: false,
      referencia: 'XBOX-REF',
      pinGiftCard: 'XBX-1111-2222-3333',
      monto: 300.0,
      nuevoSaldoCuenta: 700.0,
      codigoRespuesta: 'APROBADO',
      mensajeRespuesta: 'Operación realizada con éxito',
      estadoTransaccion: 'EXITOSA',
      fechaTransaccion: '2026-11-30T14:30:00',
      correoTitular: 'uriel@gmail.com',
      nombreTitular: 'Uriel Aguayo',
      leyendaProducto:
          'Canjea tu PIN en microsoft.com/redeem.\nVigencia 90 días a partir de la compra.',
    );

    final bytes = await ReceiptPdfService.buildTransactionPdf(tx);
    expect(bytes.length, greaterThan(1000));
    expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
  });
}

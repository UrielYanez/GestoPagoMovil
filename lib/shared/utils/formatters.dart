import 'package:intl/intl.dart';

class GpFormatters {
  GpFormatters._();

  static final NumberFormat _mxnFormat =
      NumberFormat.currency(locale: 'es_MX', symbol: '\$', decimalDigits: 2);

  static final NumberFormat _thousandsFormat = NumberFormat('#,##0.##', 'es_MX');

  static String currency(num? amount) {
    final v = amount?.toDouble() ?? 0.0;
    return _mxnFormat.format(v);
  }

  static String numberWithCommas(num? value) {
    if (value == null) return '';
    return _thousandsFormat.format(value);
  }

  static String dateTime(String? iso) {
    if (iso == null || iso.trim().isEmpty) return '—';
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return iso;
    final dd = parsed.day.toString().padLeft(2, '0');
    final mm = _shortMonth(parsed.month);
    final yyyy = parsed.year;
    final hh = parsed.hour.toString().padLeft(2, '0');
    final min = parsed.minute.toString().padLeft(2, '0');
    return '$dd $mm $yyyy · $hh:$min';
  }

  static String accountTypeLabel(String? rol) {
    if (rol == 'ADMIN') return 'Cuenta administrativa';
    return 'Cuenta personal';
  }

  static String depositOriginLabel(String? origen) {
    switch (origen) {
      case 'APERTURA_CUENTA':
        return 'Apertura de cuenta';
      case 'DEPOSITO_ADMIN':
        return 'Abono administrativo';
      default:
        return 'Ingreso de saldo';
    }
  }

  static String _shortMonth(int month) {
    const months = [
      'ene', 'feb', 'mar', 'abr', 'may', 'jun',
      'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
    ];
    return months[(month - 1).clamp(0, 11)];
  }
}

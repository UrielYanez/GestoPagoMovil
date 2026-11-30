import 'package:flutter/services.dart';

class SelectOption {
  final String id;
  final String label;
  const SelectOption(this.id, this.label);
}

class PasswordRuleCheck {
  final String label;
  final bool met;
  const PasswordRuleCheck(this.label, this.met);
}

class GpValidators {
  GpValidators._();

  static final RegExp regexLetras =
      RegExp(r'^(?=.*[a-zA-ZáéíóúÁÉÍÓÚñÑ])[a-zA-ZáéíóúÁÉÍÓÚñÑ\s]+$');
  static final RegExp regexCurp =
      RegExp(r'^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z\d]\d$');
  static final RegExp regexRfc =
      RegExp(r'^[A-ZÑ&]{3,4}\d{6}[A-V1-9][A-Z1-9][0-9A]$');
  static final RegExp regexEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp regexPassword = RegExp(
      r'^(?=.*\d)(?=.*[a-z])(?=.*[A-Z])(?=.*[@#$%^&+=!_\-]).{8,}$');
  static final RegExp regexTelefono10 = RegExp(r'^\d{10}$');
  static final RegExp regexCp5 = RegExp(r'^\d{5}$');
  static final RegExp regexOtp6 = RegExp(r'^\d{6}$');

  static const List<SelectOption> sexoOptions = [
    SelectOption('MASCULINO', 'Masculino'),
    SelectOption('FEMENINO', 'Femenino'),
    SelectOption('OTRO', 'Otro'),
    SelectOption('PREFIERO_NO_DECIRLO', 'Prefiero no decirlo'),
  ];

  static const List<SelectOption> nacionalidadOptions = [
    SelectOption('MEXICANA', 'Mexicana'),
  ];

  static const List<SelectOption> estadoCivilOptions = [
    SelectOption('SOLTERO', 'Soltero(a)'),
    SelectOption('CASADO', 'Casado(a)'),
    SelectOption('DIVORCIADO', 'Divorciado(a)'),
    SelectOption('VIUDO', 'Viudo(a)'),
    SelectOption('CONCUBINATO', 'Concubinato'),
  ];

  static const List<SelectOption> paisOptions = [
    SelectOption('MEXICO', 'México'),
  ];

  static const List<SelectOption> estatusCuentaOptions = [
    SelectOption('ACTIVA', 'Activa'),
    SelectOption('INACTIVA', 'Inactiva'),
    SelectOption('BLOQUEADA', 'Bloqueada'),
  ];

  static const List<SelectOption> rolOptions = [
    SelectOption('CLIENTE', 'Cliente'),
    SelectOption('ADMIN', 'Administrador'),
  ];

  static const List<SelectOption> categoriasGestoPago = [
    SelectOption('1', 'Recargas Movistar'),
    SelectOption('2', 'Recargas Telcel'),
    SelectOption('3', 'Recargas AT&T'),
    SelectOption('4', 'Recargas Unefon'),
    SelectOption('5', 'Pago de Servicios'),
    SelectOption('6', 'Nextel / Telefonía'),
    SelectOption('7', 'Impuestos y Gobierno'),
    SelectOption('8', 'Productos Financieros'),
    SelectOption('9', 'Venta por Catálogo'),
    SelectOption('10', 'Pines y Tarjetas Prepago'),
    SelectOption('11', 'Entretenimiento y Gift Cards'),
    SelectOption('12', 'Recargas Virgin Mobile'),
    SelectOption('13', 'Otras Recargas y Telefonía Virtual'),
    SelectOption('14', 'Seguros'),
    SelectOption('15', 'Agua Potable'),
    SelectOption('16', 'Juegos y Sorteos'),
    SelectOption('17', 'Recargas MazTiempo'),
    SelectOption('18', 'Autopistas y Transportes'),
    SelectOption('19', 'Internet Prepago'),
    SelectOption('50', 'Pagos Digitales y SPEI'),
    SelectOption('60', 'Envíos de Dinero / Cash-In'),
  ];

  static const Set<String> _passwordKeys = {'password', 'nuevaPassword'};

  static bool isBlank(String? value) => value == null || value.trim().isEmpty;

  static dynamic sanitizePayload(dynamic data) {
    if (data == null) return null;
    if (data is List) {
      return data.map(sanitizePayload).toList();
    }
    if (data is Map) {
      final cleaned = <String, dynamic>{};
      data.forEach((key, value) {
        if (value == null) return;
        final k = key.toString();
        if (value is String) {
          cleaned[k] = _passwordKeys.contains(k) ? value : value.trim();
        } else if (value is Map || value is List) {
          cleaned[k] = sanitizePayload(value);
        } else {
          cleaned[k] = value;
        }
      });
      return cleaned;
    }
    return data;
  }

  static Map<String, dynamic> stripEmptyOptionals(Map<String, dynamic> obj) {
    final result = <String, dynamic>{};
    obj.forEach((key, value) {
      if (value == null) return;
      if (value is String) {
        final trimmed = value.trim();
        if (trimmed.isEmpty) return;
        result[key] = trimmed;
      } else {
        result[key] = value;
      }
    });
    return result;
  }

  static String? validateRequiredName(String value, String label) {
    final v = value.trim();
    if (v.isEmpty) return '$label es obligatorio.';
    if (v.length < 2 || v.length > 50) {
      return '$label debe tener entre 2 y 50 caracteres.';
    }
    if (!regexLetras.hasMatch(v)) {
      return '$label solo puede contener letras y espacios.';
    }
    return null;
  }

  static String? validateOptionalName(String? value, String label) {
    if (value == null || value.trim().isEmpty) return null;
    final v = value.trim();
    if (v.length > 50) return '$label no puede exceder los 50 caracteres.';
    if (!regexLetras.hasMatch(v)) {
      return '$label solo puede contener letras y espacios.';
    }
    return null;
  }

  static String? validateBirthDateAdult(String dateStr) {
    final v = dateStr.trim();
    if (v.isEmpty) return 'La fecha de nacimiento es obligatoria.';
    final parts = v.split('-').map(int.tryParse).toList();
    if (parts.length != 3 || parts.any((e) => e == null)) {
      return 'Formato de fecha inválido.';
    }
    final y = parts[0]!;
    final m = parts[1]!;
    final d = parts[2]!;
    final birth = DateTime(y, m, d);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (!birth.isBefore(today)) {
      return 'La fecha de nacimiento debe ser en el pasado.';
    }
    var age = today.year - birth.year;
    final monthDiff = today.month - birth.month;
    if (monthDiff < 0 || (monthDiff == 0 && today.day < birth.day)) {
      age--;
    }
    if (age < 18) return 'Debes ser mayor de edad (18 años o más).';
    return null;
  }

  static String? validateCurp(String value) {
    final v = value.trim().toUpperCase();
    if (v.isEmpty) return 'La CURP es obligatoria.';
    if (!regexCurp.hasMatch(v)) {
      return 'El formato de la CURP es inválido (18 caracteres oficiales).';
    }
    return null;
  }

  static String? validateRfc(String value) {
    final v = value.trim().toUpperCase();
    if (v.isEmpty) return 'El RFC es obligatorio.';
    if (!regexRfc.hasMatch(v)) {
      return 'El formato del RFC es inválido (12 o 13 caracteres).';
    }
    return null;
  }

  static String? validateEmail(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'El correo electrónico es obligatorio.';
    if (v.length > 100) return 'El correo no puede exceder los 100 caracteres.';
    if (!regexEmail.hasMatch(v)) {
      return 'Debe tener un formato de correo electrónico válido.';
    }
    return null;
  }

  static String? validatePassword(String value) {
    if (value.isEmpty) return 'La contraseña es obligatoria.';
    if (!regexPassword.hasMatch(value)) {
      return 'Mínimo 8 caracteres, una mayúscula, una minúscula, un número y un carácter especial (@#\$%^&+=!_-).';
    }
    return null;
  }

  static String? validatePhone10(String value, {bool required = true}) {
    final v = value.trim();
    if (v.isEmpty) return required ? 'El teléfono móvil es obligatorio.' : null;
    if (!regexTelefono10.hasMatch(v)) {
      return 'El teléfono debe contener exactamente 10 dígitos numéricos.';
    }
    return null;
  }

  static String? validateCodigoPostal(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'El código postal es obligatorio.';
    if (!regexCp5.hasMatch(v)) {
      return 'El código postal debe contener exactamente 5 dígitos.';
    }
    return null;
  }

  static String? validateRequiredText(String value, String label) {
    if (value.trim().isEmpty) return '$label es obligatorio.';
    return null;
  }

  static double? parseFormattedNumber(String? raw) {
    if (raw == null) return null;
    final normalized = raw.replaceAll(',', '').trim();
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }

  static String? validatePositiveNumber(String? value, String label) {
    if (value == null || value.replaceAll(',', '').trim().isEmpty) {
      return '$label es obligatorio.';
    }
    final num = parseFormattedNumber(value);
    if (num == null || !num.isFinite) {
      return '$label debe ser un número válido.';
    }
    if (num <= 0) return '$label debe ser mayor a cero.';
    return null;
  }

  static String? validateDepositAmount(String? value) {
    if (value == null || value.replaceAll(',', '').trim().isEmpty) {
      return 'El monto a depositar es obligatorio.';
    }
    final num = parseFormattedNumber(value);
    if (num == null || !num.isFinite) {
      return 'El monto a depositar debe ser numérico.';
    }
    if (num < 1) return 'El monto mínimo de depósito es \$1.00 MXN.';
    if (num > 50000) return 'El monto máximo por depósito es \$50,000.00 MXN.';
    return null;
  }

  static String? validatePriceRange(String minStr, String maxStr) {
    final min = isBlank(minStr) ? null : double.tryParse(minStr.replaceAll(',', '').trim());
    final max = isBlank(maxStr) ? null : double.tryParse(maxStr.replaceAll(',', '').trim());
    if (!isBlank(minStr) && (min == null || min < 0)) {
      return 'El precio mínimo debe ser mayor o igual a cero.';
    }
    if (!isBlank(maxStr) && (max == null || max < 0)) {
      return 'El precio máximo debe ser mayor o igual a cero.';
    }
    if (min != null && max != null && min > max) {
      return 'El precio mínimo no puede ser mayor que el precio máximo.';
    }
    return null;
  }

  static String? validateOtp6(String value, {String label = 'código'}) {
    final v = value.trim();
    if (v.isEmpty) return 'El $label es obligatorio.';
    if (!regexOtp6.hasMatch(v)) {
      return 'El $label debe contener exactamente 6 dígitos.';
    }
    return null;
  }

  static List<PasswordRuleCheck> getPasswordChecklist(String password) {
    return [
      PasswordRuleCheck('Mínimo 8 caracteres', password.length >= 8),
      PasswordRuleCheck('Una letra mayúscula (A-Z)', RegExp(r'[A-Z]').hasMatch(password)),
      PasswordRuleCheck('Una letra minúscula (a-z)', RegExp(r'[a-z]').hasMatch(password)),
      PasswordRuleCheck('Un número (0-9)', RegExp(r'\d').hasMatch(password)),
      PasswordRuleCheck(
        'Un carácter especial (@#\$%^&+=!_-)',
        RegExp(r'[@#$%^&+=!_\-]').hasMatch(password),
      ),
    ];
  }

  static Map<String, String> validatePaymentInput({
    required String numeroCuenta,
    required String tipoOperacion,
    required bool esMontoVariable,
    required double precioCatalogo,
    required String montoIngresado,
    required String telefono,
    required String referencia,
  }) {
    final errors = <String, String>{};
    if (numeroCuenta.trim().isEmpty) {
      errors['numeroCuenta'] = 'Debes seleccionar una cuenta origen.';
    }
    if (tipoOperacion == 'RECARGA') {
      final telErr = validatePhone10(telefono, required: true);
      if (telErr != null) errors['telefono'] = telErr;
    } else if (tipoOperacion == 'PAGO_SERVICIO') {
      if (referencia.trim().isEmpty) {
        errors['referencia'] = 'La referencia o número de recibo es obligatoria.';
      }
      if (telefono.trim().isNotEmpty) {
        final telErr = validatePhone10(telefono, required: false);
        if (telErr != null) errors['telefono'] = telErr;
      }
    }

    if (esMontoVariable) {
      final min = precioCatalogo > 0 ? precioCatalogo : 5.0;
      final monto = parseFormattedNumber(montoIngresado);
      if (montoIngresado.trim().isEmpty || monto == null) {
        errors['monto'] = 'El monto del servicio es obligatorio.';
      } else if (monto < min || monto > 25000) {
        errors['monto'] =
            'El monto debe estar entre \$${min.toStringAsFixed(2)} y \$25,000.00 MXN.';
      }
    }
    return errors;
  }

  static String formatThousandsInput(String raw) {
    final clean = raw.replaceAll(RegExp(r'[^0-9.]'), '');
    if (clean.isEmpty) return '';
    final dotIdx = clean.indexOf('.');
    String intPart = dotIdx >= 0 ? clean.substring(0, dotIdx) : clean;
    final decPart =
        dotIdx >= 0 ? clean.substring(dotIdx + 1).replaceAll('.', '').substring(0, clean.substring(dotIdx + 1).replaceAll('.', '').length.clamp(0, 2)) : null;
    if (intPart.length > 1 && intPart.startsWith('0')) {
      intPart = int.parse(intPart).toString();
    }
    final formattedInt = intPart.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    if (dotIdx >= 0) {
      return '${formattedInt.isEmpty ? '0' : formattedInt}.${decPart ?? ''}';
    }
    return formattedInt;
  }
}

class ThousandsCommaInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = GpValidators.formatThousandsInput(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

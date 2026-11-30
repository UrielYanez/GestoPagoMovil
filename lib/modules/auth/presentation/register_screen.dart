import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../shared/widgets/gp_alert.dart';
import '../../../shared/widgets/gp_brand_header.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_cp_address_selector.dart';
import '../../../shared/widgets/gp_password_field.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../data/auth_api.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _step = 1;
  bool _submitting = false;
  String? _apiError;
  Map<String, String> _errors = {};

  final _nombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _apellidoPatCtrl = TextEditingController();
  final _apellidoMatCtrl = TextEditingController();
  final _fechaNacCtrl = TextEditingController();
  final _curpCtrl = TextEditingController();
  final _rfcCtrl = TextEditingController();
  String _sexo = '';
  String _nacionalidad = 'MEXICANA';
  String _estadoCivil = '';

  final _correoCtrl = TextEditingController();
  final _telMovilCtrl = TextEditingController();
  final _telAltCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();

  final _calleCtrl = TextEditingController();
  final _numExtCtrl = TextEditingController();
  final _numIntCtrl = TextEditingController();
  final _cpCtrl = TextEditingController();
  final _coloniaCtrl = TextEditingController();
  final _municipioCtrl = TextEditingController();
  final _estadoCtrl = TextEditingController();
  String _pais = 'MEXICO';

  final _ocupacionCtrl = TextEditingController();
  final _empresaCtrl = TextEditingController();
  final _ingresoCtrl = TextEditingController();

  @override
  void dispose() {
    for (final c in [
      _nombreCtrl,
      _segundoNombreCtrl,
      _apellidoPatCtrl,
      _apellidoMatCtrl,
      _fechaNacCtrl,
      _curpCtrl,
      _rfcCtrl,
      _correoCtrl,
      _telMovilCtrl,
      _telAltCtrl,
      _passwordCtrl,
      _confirmPassCtrl,
      _calleCtrl,
      _numExtCtrl,
      _numIntCtrl,
      _cpCtrl,
      _coloniaCtrl,
      _municipioCtrl,
      _estadoCtrl,
      _ocupacionCtrl,
      _empresaCtrl,
      _ingresoCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _clearError(String field) {
    if (_errors.containsKey(field)) {
      setState(() => _errors.remove(field));
    }
  }

  Map<String, String> _validateCurrentStep() {
    final errs = <String, String>{};
    void assign(String k, String? m) {
      if (m != null) errs[k] = m;
    }

    if (_step == 1) {
      assign('nombre', GpValidators.validateRequiredName(_nombreCtrl.text, 'El nombre'));
      assign('segundoNombre',
          GpValidators.validateOptionalName(_segundoNombreCtrl.text, 'El segundo nombre'));
      assign('apellidoPaterno',
          GpValidators.validateRequiredName(_apellidoPatCtrl.text, 'El apellido paterno'));
      assign('apellidoMaterno',
          GpValidators.validateRequiredName(_apellidoMatCtrl.text, 'El apellido materno'));
      assign('fechaNacimiento',
          GpValidators.validateBirthDateAdult(_fechaNacCtrl.text));
      assign('curp', GpValidators.validateCurp(_curpCtrl.text));
      assign('rfc', GpValidators.validateRfc(_rfcCtrl.text));
      assign('sexo', GpValidators.validateRequiredText(_sexo, 'El sexo'));
      assign('nacionalidad',
          GpValidators.validateRequiredText(_nacionalidad, 'La nacionalidad'));
      assign('estadoCivil',
          GpValidators.validateRequiredText(_estadoCivil, 'El estado civil'));
    } else if (_step == 2) {
      assign('correoElectronico', GpValidators.validateEmail(_correoCtrl.text));
      assign('telefonoMovil',
          GpValidators.validatePhone10(_telMovilCtrl.text, required: true));
      assign('telefonoAlternativo',
          GpValidators.validatePhone10(_telAltCtrl.text, required: false));
      assign('password', GpValidators.validatePassword(_passwordCtrl.text));
      if (_passwordCtrl.text != _confirmPassCtrl.text) {
        errs['confirmPassword'] = 'Las contraseñas no coinciden.';
      }
    } else if (_step == 3) {
      assign('calle', GpValidators.validateRequiredText(_calleCtrl.text, 'La calle'));
      assign('numeroExterior',
          GpValidators.validateRequiredText(_numExtCtrl.text, 'El número exterior'));
      assign('codigoPostal', GpValidators.validateCodigoPostal(_cpCtrl.text));
      assign('colonia', GpValidators.validateRequiredText(_coloniaCtrl.text, 'La colonia'));
      assign('municipio',
          GpValidators.validateRequiredText(_municipioCtrl.text, 'El municipio'));
      assign('estado', GpValidators.validateRequiredText(_estadoCtrl.text, 'El estado'));
      assign('pais', GpValidators.validateRequiredText(_pais, 'El país'));
    } else {
      assign('ocupacion',
          GpValidators.validateRequiredText(_ocupacionCtrl.text, 'La ocupación'));
      assign('empresa',
          GpValidators.validateRequiredText(_empresaCtrl.text, 'La empresa'));
      assign('ingresoMensual',
          GpValidators.validatePositiveNumber(_ingresoCtrl.text, 'El ingreso mensual'));
    }
    return errs;
  }

  void _nextStep() {
    final errs = _validateCurrentStep();
    setState(() {
      _errors = errs;
      _apiError = null;
    });
    if (errs.isNotEmpty) {
      GpToast.warning(
        context,
        'Revisa los campos marcados',
        detail: errs.values.first,
      );
      return;
    }
    setState(() => _step++);
  }

  Future<void> _submit() async {
    final errs = _validateCurrentStep();
    setState(() {
      _errors = errs;
      _apiError = null;
    });
    if (errs.isNotEmpty) {
      GpToast.warning(context, 'Revisa los campos obligatorios');
      return;
    }

    setState(() => _submitting = true);
    try {
      final payload = GpValidators.stripEmptyOptionals({
        'nombre': _nombreCtrl.text,
        'segundoNombre': _segundoNombreCtrl.text,
        'apellidoPaterno': _apellidoPatCtrl.text,
        'apellidoMaterno': _apellidoMatCtrl.text,
        'fechaNacimiento': _fechaNacCtrl.text,
        'curp': _curpCtrl.text.toUpperCase(),
        'rfc': _rfcCtrl.text.toUpperCase(),
        'sexo': _sexo,
        'nacionalidad': _nacionalidad,
        'estadoCivil': _estadoCivil,
        'correoElectronico': _correoCtrl.text.trim().toLowerCase(),
        'password': _passwordCtrl.text,
        'telefonoMovil': _telMovilCtrl.text,
        'telefonoAlternativo': _telAltCtrl.text,
        'calle': _calleCtrl.text,
        'numeroExterior': _numExtCtrl.text,
        'numeroInterior': _numIntCtrl.text,
        'codigoPostal': _cpCtrl.text,
        'colonia': _coloniaCtrl.text,
        'municipio': _municipioCtrl.text,
        'estado': _estadoCtrl.text,
        'pais': _pais,
        'ocupacion': _ocupacionCtrl.text,
        'empresa': _empresaCtrl.text,
        'ingresoMensual': GpValidators.parseFormattedNumber(_ingresoCtrl.text) ?? 0,
      });

      await context.read<AuthApi>().registerClient(payload);
      if (!mounted) return;
      GpToast.success(
        context,
        'Cuenta creada exitosamente',
        detail: 'Ya puedes iniciar sesión y configurar tu 2FA.',
      );
      context.go('/login');
    } catch (e) {
      if (!mounted) return;
      final info = extractApiError(e);
      setState(() {
        _apiError = info.message;
        if (info.fieldErrors != null) {
          _errors = info.fieldErrors!;
        }
      });
      GpToast.danger(context, 'No se pudo crear la cuenta', detail: info.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year - 18, now.month, now.day),
    );
    if (picked != null) {
      _fechaNacCtrl.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      _clearError('fechaNacimiento');
    }
  }

  @override
  Widget build(BuildContext context) {
    final checklist = GpValidators.getPasswordChecklist(_passwordCtrl.text);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.go('/login'),
        ),
        title: const Row(
          children: [
            GpBrandLogo(size: 30),
            SizedBox(width: 10),
            Text('Crear cuenta'),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Campos obligatorios marcados con *.',
                style: TextStyle(fontSize: 12.5, color: context.gpMuted),
              ),
              const SizedBox(height: 12),
              Row(
                children: List.generate(4, (idx) {
                  final active = idx + 1 <= _step;
                  return Expanded(
                    child: Container(
                      height: 6,
                      margin: EdgeInsets.only(right: idx < 3 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: active
                            ? GpColors.accent
                            : context.gpSurfaceSecondary,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              if (_apiError != null) ...[
                GpAlert(type: GpAlertType.danger, message: _apiError!),
                const SizedBox(height: 12),
              ],
              GpCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Registro ($_step / 4) · ${_stepTitle()}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: context.gpForeground,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_step == 1) _buildStep1(),
                    if (_step == 2) _buildStep2(checklist),
                    if (_step == 3) _buildStep3(),
                    if (_step == 4) _buildStep4(),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        if (_step > 1) ...[
                          Expanded(
                            child: GpButton(
                              label: 'Anterior',
                              variant: GpButtonVariant.outline,
                              onPressed: () => setState(() => _step--),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: GpButton(
                            label: _step < 4 ? 'Siguiente' : 'Crear cuenta',
                            isLoading: _submitting,
                            onPressed: _step < 4 ? _nextStep : _submit,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _stepTitle() {
    switch (_step) {
      case 1:
        return 'Datos personales';
      case 2:
        return 'Contacto y seguridad';
      case 3:
        return 'Domicilio';
      default:
        return 'Datos laborales';
    }
  }

  Widget _buildStep1() {
    return Column(
      children: [
        TextField(
          controller: _nombreCtrl,
          onChanged: (_) => _clearError('nombre'),
          decoration: InputDecoration(
            labelText: 'Nombre *',
            errorText: _errors['nombre'],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _segundoNombreCtrl,
          onChanged: (_) => _clearError('segundoNombre'),
          decoration: InputDecoration(
            labelText: 'Segundo nombre (opcional)',
            errorText: _errors['segundoNombre'],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _apellidoPatCtrl,
          onChanged: (_) => _clearError('apellidoPaterno'),
          decoration: InputDecoration(
            labelText: 'Apellido paterno *',
            errorText: _errors['apellidoPaterno'],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _apellidoMatCtrl,
          onChanged: (_) => _clearError('apellidoMaterno'),
          decoration: InputDecoration(
            labelText: 'Apellido materno *',
            errorText: _errors['apellidoMaterno'],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _fechaNacCtrl,
          readOnly: true,
          onTap: _pickBirthDate,
          decoration: InputDecoration(
            labelText: 'Fecha de nacimiento *',
            hintText: 'AAAA-MM-DD',
            errorText: _errors['fechaNacimiento'],
            suffixIcon: const Icon(LucideIcons.calendar, size: 18),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _curpCtrl,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [LengthLimitingTextInputFormatter(18)],
          onChanged: (_) => _clearError('curp'),
          decoration: InputDecoration(
            labelText: 'CURP (18 caracteres) *',
            errorText: _errors['curp'],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _rfcCtrl,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [LengthLimitingTextInputFormatter(13)],
          onChanged: (_) => _clearError('rfc'),
          decoration: InputDecoration(
            labelText: 'RFC *',
            errorText: _errors['rfc'],
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _sexo.isEmpty ? null : _sexo,
          decoration: InputDecoration(
            labelText: 'Sexo *',
            errorText: _errors['sexo'],
          ),
          items: GpValidators.sexoOptions
              .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
              .toList(),
          onChanged: (v) {
            setState(() => _sexo = v ?? '');
            _clearError('sexo');
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _nacionalidad,
          decoration: InputDecoration(
            labelText: 'Nacionalidad *',
            errorText: _errors['nacionalidad'],
          ),
          items: GpValidators.nacionalidadOptions
              .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
              .toList(),
          onChanged: (v) => setState(() => _nacionalidad = v ?? 'MEXICANA'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _estadoCivil.isEmpty ? null : _estadoCivil,
          decoration: InputDecoration(
            labelText: 'Estado civil *',
            errorText: _errors['estadoCivil'],
          ),
          items: GpValidators.estadoCivilOptions
              .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
              .toList(),
          onChanged: (v) {
            setState(() => _estadoCivil = v ?? '');
            _clearError('estadoCivil');
          },
        ),
      ],
    );
  }

  Widget _buildStep2(List<PasswordRuleCheck> checklist) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _correoCtrl,
          keyboardType: TextInputType.emailAddress,
          onChanged: (_) => _clearError('correoElectronico'),
          decoration: InputDecoration(
            labelText: 'Correo electrónico *',
            errorText: _errors['correoElectronico'],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _telMovilCtrl,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          onChanged: (_) => _clearError('telefonoMovil'),
          decoration: InputDecoration(
            labelText: 'Teléfono móvil (10 dígitos) *',
            errorText: _errors['telefonoMovil'],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _telAltCtrl,
          keyboardType: TextInputType.phone,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(10),
          ],
          onChanged: (_) => _clearError('telefonoAlternativo'),
          decoration: InputDecoration(
            labelText: 'Teléfono alternativo (opcional)',
            errorText: _errors['telefonoAlternativo'],
          ),
        ),
        const SizedBox(height: 12),
        GpPasswordField(
          controller: _passwordCtrl,
          label: 'Contraseña *',
          errorText: _errors['password'],
          onChanged: (_) {
            _clearError('password');
            setState(() {});
          },
        ),
        const SizedBox(height: 10),
        ...checklist.map(
          (r) => Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Icon(
                  r.met ? LucideIcons.circleCheck : LucideIcons.circle,
                  size: 14,
                  color: r.met ? GpColors.success : context.gpMuted,
                ),
                const SizedBox(width: 8),
                Text(
                  r.label,
                  style: TextStyle(
                    fontSize: 12,
                    color: r.met ? GpColors.success : context.gpMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        GpPasswordField(
          controller: _confirmPassCtrl,
          label: 'Confirmar contraseña *',
          errorText: _errors['confirmPassword'],
          onChanged: (_) => _clearError('confirmPassword'),
        ),
      ],
    );
  }

  Widget _buildStep3() {
    return Column(
      children: [
        TextField(
          controller: _calleCtrl,
          onChanged: (_) => _clearError('calle'),
          decoration: InputDecoration(
            labelText: 'Calle *',
            errorText: _errors['calle'],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _numExtCtrl,
                onChanged: (_) => _clearError('numeroExterior'),
                decoration: InputDecoration(
                  labelText: 'No. Ext. *',
                  errorText: _errors['numeroExterior'],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _numIntCtrl,
                decoration: const InputDecoration(labelText: 'No. Int.'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GpCpAddressSelector(
          cpController: _cpCtrl,
          coloniaController: _coloniaCtrl,
          municipioController: _municipioCtrl,
          estadoController: _estadoCtrl,
          cpError: _errors['codigoPostal'],
          coloniaError: _errors['colonia'],
          municipioError: _errors['municipio'],
          estadoError: _errors['estado'],
          onChanged: () {
            _clearError('codigoPostal');
            _clearError('colonia');
            _clearError('municipio');
            _clearError('estado');
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _pais,
          decoration: InputDecoration(
            labelText: 'País *',
            errorText: _errors['pais'],
          ),
          items: GpValidators.paisOptions
              .map((o) => DropdownMenuItem(value: o.id, child: Text(o.label)))
              .toList(),
          onChanged: (v) => setState(() => _pais = v ?? 'MEXICO'),
        ),
      ],
    );
  }

  Widget _buildStep4() {
    return Column(
      children: [
        TextField(
          controller: _ocupacionCtrl,
          onChanged: (_) => _clearError('ocupacion'),
          decoration: InputDecoration(
            labelText: 'Ocupación *',
            errorText: _errors['ocupacion'],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _empresaCtrl,
          onChanged: (_) => _clearError('empresa'),
          decoration: InputDecoration(
            labelText: 'Empresa *',
            errorText: _errors['empresa'],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ingresoCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [ThousandsCommaInputFormatter()],
          onChanged: (_) => _clearError('ingresoMensual'),
          decoration: InputDecoration(
            labelText: 'Ingreso mensual (MXN) *',
            hintText: 'Ej. 15,000.00',
            prefixText: '\$ ',
            errorText: _errors['ingresoMensual'],
          ),
        ),
      ],
    );
  }
}

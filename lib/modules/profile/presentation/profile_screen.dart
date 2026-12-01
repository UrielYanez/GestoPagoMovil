import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/validation/validators.dart';
import '../../../shared/models/api_models.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gp_alert.dart';
import '../../../shared/widgets/gp_badge.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_confirm_dialog.dart';
import '../../../shared/widgets/gp_cp_address_selector.dart';
import '../../../shared/widgets/gp_loading_view.dart';
import '../../../shared/widgets/gp_otp_input.dart';
import '../../../shared/widgets/gp_password_field.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../../auth/data/auth_api.dart';
import '../data/profile_api.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  ClienteModel? _profile;
  bool _loading = true;
  bool _saving = false;
  Map<String, String> _errors = {};

  final _nombreCtrl = TextEditingController();
  final _segundoNombreCtrl = TextEditingController();
  final _apellidoPatCtrl = TextEditingController();
  final _apellidoMatCtrl = TextEditingController();
  final _correoCtrl = TextEditingController();
  final _telMovilCtrl = TextEditingController();
  final _telAltCtrl = TextEditingController();
  String _ocupacion = '';
  final _empresaCtrl = TextEditingController();
  String _ingresoMensualId = '';
  final _calleCtrl = TextEditingController();
  final _numExtCtrl = TextEditingController();
  final _numIntCtrl = TextEditingController();
  final _cpCtrl = TextEditingController();
  final _coloniaCtrl = TextEditingController();
  final _municipioCtrl = TextEditingController();
  final _estadoCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _nombreCtrl,
      _segundoNombreCtrl,
      _apellidoPatCtrl,
      _apellidoMatCtrl,
      _correoCtrl,
      _telMovilCtrl,
      _telAltCtrl,
      _empresaCtrl,
      _calleCtrl,
      _numExtCtrl,
      _numIntCtrl,
      _cpCtrl,
      _coloniaCtrl,
      _municipioCtrl,
      _estadoCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final p = await context.read<ProfileApi>().getMyProfile();
      if (!mounted) return;
      _profile = p;
      _nombreCtrl.text = p.nombre;
      _segundoNombreCtrl.text = p.segundoNombre ?? '';
      _apellidoPatCtrl.text = p.apellidoPaterno;
      _apellidoMatCtrl.text = p.apellidoMaterno;
      _correoCtrl.text = p.correoElectronico;
      _telMovilCtrl.text = p.telefonoMovil;
      _telAltCtrl.text = p.telefonoAlternativo ?? '';
      _ocupacion = p.ocupacion;
      _empresaCtrl.text = p.empresa;
      _ingresoMensualId = GpValidators.resolveIngresoMensualId(p.ingresoMensual);
      _calleCtrl.text = p.calle;
      _numExtCtrl.text = p.numeroExterior;
      _numIntCtrl.text = p.numeroInterior ?? '';
      _cpCtrl.text = p.codigoPostal;
      _coloniaCtrl.text = p.colonia;
      _municipioCtrl.text = p.municipio;
      _estadoCtrl.text = p.estado;
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'Error al cargar perfil',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _validateField(String field) {
    return GpValidators.validateProfileField(
      field,
      nombre: _nombreCtrl.text,
      segundoNombre: _segundoNombreCtrl.text,
      apellidoPaterno: _apellidoPatCtrl.text,
      apellidoMaterno: _apellidoMatCtrl.text,
      correoElectronico: _correoCtrl.text,
      telefonoMovil: _telMovilCtrl.text,
      telefonoAlternativo: _telAltCtrl.text,
      ocupacion: _ocupacion,
      empresa: _empresaCtrl.text,
      ingresoMensual: _ingresoMensualId,
      calle: _calleCtrl.text,
      numeroExterior: _numExtCtrl.text,
      codigoPostal: _cpCtrl.text,
      colonia: _coloniaCtrl.text,
      municipio: _municipioCtrl.text,
      estado: _estadoCtrl.text,
    );
  }

  void _validateFieldLive(String field) {
    final msg = _validateField(field);
    setState(() {
      if (msg != null) {
        _errors[field] = msg;
      } else {
        _errors.remove(field);
      }
    });
  }

  Future<void> _save() async {
    if (_profile == null) return;
    final errs = <String, String>{};
    for (final f in const [
      'nombre',
      'segundoNombre',
      'apellidoPaterno',
      'apellidoMaterno',
      'correoElectronico',
      'telefonoMovil',
      'telefonoAlternativo',
      'ocupacion',
      'empresa',
      'ingresoMensual',
      'calle',
      'numeroExterior',
      'codigoPostal',
      'colonia',
      'municipio',
      'estado',
    ]) {
      final msg = _validateField(f);
      if (msg != null) errs[f] = msg;
    }

    setState(() => _errors = errs);
    if (errs.isNotEmpty) {
      GpToast.warning(context, 'Corrige los campos marcados',
          detail: errs.values.first);
      return;
    }

    setState(() => _saving = true);
    try {
      final payload = GpValidators.stripEmptyOptionals({
        'id': _profile!.id,
        'nombre': _nombreCtrl.text,
        'segundoNombre': _segundoNombreCtrl.text,
        'apellidoPaterno': _apellidoPatCtrl.text,
        'apellidoMaterno': _apellidoMatCtrl.text,
        'correoElectronico': _correoCtrl.text.trim().toLowerCase(),
        'telefonoMovil': _telMovilCtrl.text,
        'telefonoAlternativo': _telAltCtrl.text,
        'ocupacion': _ocupacion,
        'empresa': _empresaCtrl.text,
        'ingresoMensual':
            GpValidators.parseFormattedNumber(_ingresoMensualId) ?? 0,
        'calle': _calleCtrl.text,
        'numeroExterior': _numExtCtrl.text,
        'numeroInterior': _numIntCtrl.text,
        'codigoPostal': _cpCtrl.text,
        'colonia': _coloniaCtrl.text,
        'municipio': _municipioCtrl.text,
        'estado': _estadoCtrl.text,
      });

      final updated = await context.read<ProfileApi>().updateProfile(payload);
      if (!mounted) return;
      setState(() => _profile = updated);
      await context.read<AuthProvider>().refreshSession();
      if (!mounted) return;
      GpToast.success(context, 'Perfil actualizado');
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'No se pudo actualizar',
            detail: extractApiError(e).message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deactivate() async {
    if (_profile == null) return;
    final ok = await showGpConfirmDialog(
      context: context,
      title: 'Desactivar cuenta',
      description:
          'Se cerrará tu sesión y podrás reactivarla después desde el acceso principal validando CURP y RFC.',
      confirmLabel: 'Sí, desactivar',
      isDanger: true,
    );
    if (!ok || !mounted) return;
    try {
      await context.read<ProfileApi>().deactivateProfile(_profile!.id);
      if (!mounted) return;
      GpToast.info(context, 'Cuenta desactivada');
      await context.read<AuthProvider>().logout();
    } catch (e) {
      if (mounted) {
        GpToast.danger(context, 'No se pudo desactivar',
            detail: extractApiError(e).message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProv = context.watch<ThemeProvider>();

    if (_loading) {
      return const GpLoadingView(message: 'Cargando perfil...');
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Mi perfil',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: context.gpForeground,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: context.gpSurfaceSecondary,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: context.gpBorder),
                ),
                child: Text(
                  GpFormatters.accountTypeLabel(auth.session?.rol),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: context.gpForeground,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(LucideIcons.shieldCheck,
                            size: 18, color: GpColors.accent),
                        const SizedBox(width: 8),
                        Text(
                          'Identificación oficial',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: context.gpForeground,
                          ),
                        ),
                      ],
                    ),
                    if (_profile != null)
                      GpStatusBadge(
                          status: _profile!.activo ? 'ACTIVO' : 'INACTIVO'),
                  ],
                ),
                const SizedBox(height: 12),
                _readonlyRow('CURP', _profile?.curp ?? '—'),
                _readonlyRow('RFC', _profile?.rfc ?? '—'),
                _readonlyRow(
                    'Fecha de nacimiento', _profile?.fechaNacimiento ?? '—'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Seguridad y apariencia',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.gpForeground,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Modo oscuro'),
                  subtitle: const Text('Cambia entre tema oscuro y claro'),
                  value: themeProv.isDark,
                  onChanged: (_) => themeProv.toggle(),
                ),
                if (auth.biometricAvailable)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Bloqueo biométrico / PIN'),
                    subtitle: const Text(
                        'Solicita huella, rostro o PIN al reabrir la app'),
                    value: auth.biometricEnabled,
                    onChanged: (v) async {
                      final ok = await auth.setBiometricEnabled(v);
                      if (!ok && context.mounted) {
                        GpToast.warning(context, 'Autenticación cancelada');
                      }
                    },
                  ),
                const Divider(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.qrCode, color: GpColors.accent),
                  title: const Text('Google Authenticator (2FA)'),
                  subtitle: const Text(
                    'Vincula o regenera tu código QR exclusivo por correo y rol',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: GpButton(
                    label: 'Vincular QR',
                    variant: GpButtonVariant.outline,
                    compact: true,
                    onPressed: _openTwoFactorDialog,
                  ),
                ),
              ],
            ),
          ),
          if (_profile != null) ...[
            const SizedBox(height: 12),
            GpCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Datos personales, laborales y domicilio',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: context.gpForeground,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _nombreCtrl,
                    onChanged: (_) => _validateFieldLive('nombre'),
                    decoration: InputDecoration(
                        labelText: 'Nombre *', errorText: _errors['nombre']),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _segundoNombreCtrl,
                    onChanged: (_) => _validateFieldLive('segundoNombre'),
                    decoration: InputDecoration(
                        labelText: 'Segundo nombre',
                        errorText: _errors['segundoNombre']),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _apellidoPatCtrl,
                    onChanged: (_) => _validateFieldLive('apellidoPaterno'),
                    decoration: InputDecoration(
                        labelText: 'Apellido paterno *',
                        errorText: _errors['apellidoPaterno']),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _apellidoMatCtrl,
                    onChanged: (_) => _validateFieldLive('apellidoMaterno'),
                    decoration: InputDecoration(
                        labelText: 'Apellido materno *',
                        errorText: _errors['apellidoMaterno']),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _correoCtrl,
                    onChanged: (_) => _validateFieldLive('correoElectronico'),
                    decoration: InputDecoration(
                        labelText: 'Correo *',
                        errorText: _errors['correoElectronico']),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _telMovilCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    onChanged: (_) => _validateFieldLive('telefonoMovil'),
                    decoration: InputDecoration(
                        labelText: 'Teléfono móvil *',
                        errorText: _errors['telefonoMovil']),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _telAltCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    onChanged: (_) => _validateFieldLive('telefonoAlternativo'),
                    decoration: InputDecoration(
                        labelText: 'Teléfono alternativo',
                        errorText: _errors['telefonoAlternativo']),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _ocupacion.isEmpty ? null : _ocupacion,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Ocupación *',
                      errorText: _errors['ocupacion'],
                    ),
                    items: (_ocupacion.isNotEmpty &&
                            !GpValidators.ocupacionOptions
                                .any((o) => o.id == _ocupacion)
                        ? [
                            SelectOption(_ocupacion, _ocupacion),
                            ...GpValidators.ocupacionOptions,
                          ]
                        : GpValidators.ocupacionOptions)
                        .map(
                          (o) => DropdownMenuItem(
                            value: o.id,
                            child: Text(o.label, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      _ocupacion = v ?? '';
                      _validateFieldLive('ocupacion');
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _empresaCtrl,
                    onChanged: (_) => _validateFieldLive('empresa'),
                    decoration: InputDecoration(
                        labelText: 'Empresa *', errorText: _errors['empresa']),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue:
                        _ingresoMensualId.isEmpty ? null : _ingresoMensualId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Ingreso mensual (MXN) *',
                      errorText: _errors['ingresoMensual'],
                    ),
                    items: GpValidators.ingresoMensualOptions
                        .map(
                          (o) => DropdownMenuItem(
                            value: o.id,
                            child: Text(o.label, overflow: TextOverflow.ellipsis),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      _ingresoMensualId = v ?? '';
                      _validateFieldLive('ingresoMensual');
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _calleCtrl,
                    onChanged: (_) => _validateFieldLive('calle'),
                    decoration: InputDecoration(
                        labelText: 'Calle *', errorText: _errors['calle']),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _numExtCtrl,
                          decoration: InputDecoration(
                              labelText: 'No. Ext. *',
                              errorText: _errors['numeroExterior']),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _numIntCtrl,
                          decoration:
                              const InputDecoration(labelText: 'No. Int.'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GpCpAddressSelector(
                    cpController: _cpCtrl,
                    coloniaController: _coloniaCtrl,
                    municipioController: _municipioCtrl,
                    estadoController: _estadoCtrl,
                    cpError: _errors['codigoPostal'],
                    coloniaError: _errors['colonia'],
                    municipioError: _errors['municipio'],
                    estadoError: _errors['estado'],
                  ),
                  const SizedBox(height: 16),
                  GpButton(
                    label: 'Guardar cambios',
                    icon: LucideIcons.save,
                    fullWidth: true,
                    isLoading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GpButton(
              label: 'Desactivar mi cuenta',
              variant: GpButtonVariant.danger,
              icon: LucideIcons.userX,
              fullWidth: true,
              onPressed: _deactivate,
            ),
          ],
          const SizedBox(height: 10),
          GpButton(
            label: 'Cerrar sesión',
            variant: GpButtonVariant.outline,
            icon: LucideIcons.logOut,
            fullWidth: true,
            onPressed: () => auth.logout(),
          ),
        ],
      ),
    );
  }

  Future<void> _openTwoFactorDialog() async {
    final passCtrl = TextEditingController();
    final otpCtrl = TextEditingController();
    LoginResponseModel? setupData;
    String? errMsg;
    bool busy = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Row(
            children: [
              const Icon(LucideIcons.qrCode, color: GpColors.accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  setupData == null
                      ? 'Confirmar identidad'
                      : 'Vincular Authenticator',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: ctx.gpForeground,
                  ),
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (errMsg != null) ...[
                  GpAlert(message: errMsg!, type: GpAlertType.danger),
                  const SizedBox(height: 10),
                ],
                if (setupData == null) ...[
                  Text(
                    'Ingresa tu contraseña actual para generar un nuevo código QR TOTP para ${context.read<AuthProvider>().session?.correo ?? ''}.',
                    style: TextStyle(fontSize: 12.5, color: ctx.gpMuted),
                  ),
                  const SizedBox(height: 12),
                  GpPasswordField(
                    controller: passCtrl,
                    label: 'Contraseña actual *',
                  ),
                ] else ...[
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: GpColors.accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: GpColors.accent.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      'Cuenta: ${setupData!.correo} (${setupData!.rol == 'ADMIN' ? 'Administrador' : 'Personal'})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ctx.gpForeground,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (setupData!.otpAuthUri != null &&
                      setupData!.otpAuthUri!.isNotEmpty)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: QrImageView(
                          data: setupData!.otpAuthUri!,
                          size: 168,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ),
                  if (setupData!.secretManual != null &&
                      setupData!.secretManual!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: SelectableText(
                            setupData!.secretManual!,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(LucideIcons.copy, size: 17),
                          onPressed: () {
                            Clipboard.setData(
                                ClipboardData(text: setupData!.secretManual!));
                            GpToast.success(ctx, 'Clave copiada');
                          },
                        ),
                      ],
                    ),
                  ],
                  if (setupData!.otpAuthUri != null &&
                      setupData!.otpAuthUri!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    GpButton(
                      label: 'Abrir en Google Authenticator',
                      variant: GpButtonVariant.outline,
                      icon: LucideIcons.externalLink,
                      compact: true,
                      onPressed: () async {
                        final uri = Uri.parse(setupData!.otpAuthUri!);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(uri,
                              mode: LaunchMode.externalApplication);
                        }
                      },
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    'Ingresa el código de 6 dígitos generado para confirmar:',
                    style: TextStyle(fontSize: 12, color: ctx.gpMuted),
                  ),
                  const SizedBox(height: 8),
                  Center(child: GpOtpInput(controller: otpCtrl)),
                ],
              ],
            ),
          ),
          actions: [
            GpButton(
              label: 'Cancelar',
              variant: GpButtonVariant.outline,
              compact: true,
              onPressed: busy ? null : () => Navigator.of(ctx).pop(false),
            ),
            if (setupData == null)
              GpButton(
                label: 'Generar QR',
                compact: true,
                isLoading: busy,
                onPressed: () async {
                  if (passCtrl.text.trim().isEmpty) {
                    setModalState(
                        () => errMsg = 'Ingresa tu contraseña actual.');
                    return;
                  }
                  setModalState(() {
                    busy = true;
                    errMsg = null;
                  });
                  try {
                    final res = await context
                        .read<AuthApi>()
                        .iniciarVinculacion2fa(passCtrl.text);
                    setModalState(() {
                      setupData = res;
                      busy = false;
                    });
                  } catch (e) {
                    setModalState(() {
                      busy = false;
                      errMsg = extractApiError(e).message;
                    });
                  }
                },
              )
            else
              GpButton(
                label: 'Confirmar',
                compact: true,
                isLoading: busy,
                onPressed: () async {
                  final otpErr = GpValidators.validateOtp6(otpCtrl.text,
                      label: 'código');
                  if (otpErr != null) {
                    setModalState(() => errMsg = otpErr);
                    return;
                  }
                  setModalState(() {
                    busy = true;
                    errMsg = null;
                  });
                  try {
                    await context
                        .read<AuthApi>()
                        .confirmarVinculacion2fa(otpCtrl.text.trim());
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  } catch (e) {
                    setModalState(() {
                      busy = false;
                      errMsg = extractApiError(e).message;
                    });
                  }
                },
              ),
          ],
        ),
      ),
    );
    passCtrl.dispose();
    otpCtrl.dispose();
    if (confirmed == true && mounted) {
      GpToast.success(context, 'Google Authenticator vinculado');
    }
  }

  Widget _readonlyRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12.5, color: context.gpMuted)),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: context.gpForeground,
            ),
          ),
        ],
      ),
    );
  }
}

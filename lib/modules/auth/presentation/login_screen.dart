import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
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
import '../../../shared/widgets/gp_brand_header.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_confirm_dialog.dart';
import '../../../shared/widgets/gp_otp_input.dart';
import '../../../shared/widgets/gp_password_field.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../data/auth_api.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _correoCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();

  int _step = 1;
  bool _submitting = false;
  bool _verifying2fa = false;
  bool _sendingBackup = false;
  bool _relinkMode = false;
  bool _pendingForceTakeover = false;
  String? _correoError;
  String? _passwordError;
  String? _otpError;
  String? _generalError;
  String? _conflictBanner;
  String? _sessionNoticeBanner;
  LoginResponseModel? _challenge;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final auth = context.read<AuthProvider>();
      final notice = auth.sessionNotice;
      if (notice != null && notice.isNotEmpty) {
        auth.consumeSessionNotice();
        setState(() => _sessionNoticeBanner = notice);
        GpToast.warning(context, 'Sesión finalizada', detail: notice);
      }
    });
  }

  @override
  void dispose() {
    _correoCtrl.dispose();
    _passwordCtrl.dispose();
    _otpCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitStep1() async {
    final cErr = GpValidators.validateEmail(_correoCtrl.text);
    final pErr =
        _passwordCtrl.text.isEmpty ? 'Ingresa tu contraseña.' : null;
    setState(() {
      _correoError = cErr;
      _passwordError = pErr;
      _generalError = null;
      _conflictBanner = null;
      _pendingForceTakeover = false;
    });
    if (cErr != null || pErr != null) return;

    setState(() => _submitting = true);
    try {
      final data = await context.read<AuthApi>().login(
            correo: _correoCtrl.text.trim(),
            password: _passwordCtrl.text,
          );
      if (!mounted) return;
      if (!data.requiere2fa && data.token != null && data.token!.isNotEmpty) {
        await context.read<AuthProvider>().setAuthenticatedSession(data);
        if (!mounted) return;
        GpToast.success(context, 'Sesión iniciada correctamente');
        context.go(data.rol == 'ADMIN' ? '/admin' : '/dashboard');
        return;
      }
      setState(() {
        _challenge = data;
        _step = 2;
        _relinkMode = false;
        _pendingForceTakeover = false;
        _conflictBanner = null;
        _otpCtrl.clear();
        _otpError = null;
      });
      if (!data.totpConfigurado && data.otpAuthUri != null) {
        _showQrModal(data);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _generalError = extractApiError(e).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _formatPlatformLabel(String? raw) {
    switch ((raw ?? '').trim().toUpperCase()) {
      case 'WEB':
        return 'Web';
      case 'MOVIL':
        return 'Móvil';
      default:
        return 'otro dispositivo';
    }
  }

  Future<void> _submitStep2({bool forzar = false}) async {
    if (_submitting || _verifying2fa) return;
    final otpErr = GpValidators.validateOtp6(
      _otpCtrl.text,
      label: 'código 2FA',
    );
    setState(() {
      _otpError = otpErr;
      _generalError = null;
      if (forzar) _conflictBanner = null;
    });
    if (otpErr != null || _challenge?.challengeToken == null) return;

    final effectiveForce = forzar || _pendingForceTakeover;
    setState(() {
      _verifying2fa = true;
      _submitting = true;
    });
    try {
      final data = await context.read<AuthApi>().verify2fa(
            challengeToken: _challenge!.challengeToken!,
            codigo2fa: _otpCtrl.text.trim(),
            forzarCierreSesion: effectiveForce,
            solicitarRevincularQr: _relinkMode && !effectiveForce,
          );
      if (!mounted) return;
      if (data.requiere2fa && data.otpAuthUri != null && data.otpAuthUri!.isNotEmpty) {
        setState(() {
          _challenge = data;
          _relinkMode = false;
          _pendingForceTakeover = false;
          _conflictBanner = null;
          _otpCtrl.clear();
          _otpError = null;
        });
        GpToast.success(
          context,
          'Nuevo código QR generado',
          detail: 'Escanéalo o ábrelo en Google Authenticator para ${data.correo}.',
        );
        _showQrModal(data);
        return;
      }
      _pendingForceTakeover = false;
      _conflictBanner = null;
      await context.read<AuthProvider>().setAuthenticatedSession(data);
      if (!mounted) return;
      GpToast.success(context, 'Sesión iniciada correctamente');
      context.go(data.rol == 'ADMIN' ? '/admin' : '/dashboard');
    } catch (e) {
      if (!mounted) return;
      final info = extractApiError(e);
      final detalles = info.detalles;
      final isSessionConflict = info.status == 409 &&
          (detalles?['codigoError'] == 'SESION_ACTIVA_EXISTENTE' ||
              detalles?['codigo'] == 'SESION_ACTIVA_EXISTENTE' ||
              detalles?['sesionActivaDetectada'] == true ||
              detalles?['plataformaActiva'] != null);

      if (isSessionConflict) {
        final platLabel =
            _formatPlatformLabel(detalles?['plataformaActiva']?.toString());
        final fechaRaw = detalles?['fechaInicioSesion']?.toString();
        final fechaFmt = (fechaRaw != null && fechaRaw.isNotEmpty)
            ? GpFormatters.dateTime(fechaRaw)
            : null;
        final horaLinea =
            fechaFmt != null ? '\nInicio de sesión activo: $fechaFmt.' : '';

        final confirm = await showGpConfirmDialog(
          context: context,
          title: 'Sesión activa en $platLabel',
          description:
              '${info.message}$horaLinea\n\nPor seguridad solo se permite una sesión simultánea. Si continúas, se cerrará la sesión en $platLabel y entrarás aquí.',
          confirmLabel: 'Cerrar sesión en $platLabel e iniciar aquí',
          cancelLabel: 'Cancelar',
        );
        if (!mounted) return;
        if (confirm) {
          setState(() => _pendingForceTakeover = true);
          _verifying2fa = false;
          _submitting = false;
          await _submitStep2(forzar: true);
          return;
        }
        setState(() {
          _pendingForceTakeover = false;
          _conflictBanner =
              'Tu cuenta sigue activa en $platLabel. Para entrar desde este dispositivo debes cerrar la sesión de $platLabel cuando vuelvas a verificar tu código.';
        });
      } else if (effectiveForce) {
        setState(() {
          _pendingForceTakeover = true;
          _otpCtrl.clear();
          _generalError =
              '${info.message} Ingresa el nuevo código vigente de 6 dígitos para cerrar la sesión anterior e iniciar aquí sin confirmar de nuevo.';
        });
      } else {
        setState(() => _generalError = info.message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _verifying2fa = false;
          _submitting = false;
        });
      }
    }
  }

  Future<void> _sendBackupCode({bool forRelink = false}) async {
    if (_challenge?.challengeToken == null) return;
    setState(() {
      _sendingBackup = true;
      _generalError = null;
    });
    try {
      final res = await context.read<AuthApi>().recover2fa(
            challengeToken: _challenge!.challengeToken!,
            mostrarQr: !forRelink && !(_challenge?.totpConfigurado ?? false),
          );
      if (!mounted) return;
      setState(() {
        _challenge = res;
        if (forRelink) {
          _relinkMode = true;
          _otpCtrl.clear();
          _otpError = null;
        }
      });
      GpToast.success(
        context,
        forRelink ? 'Código de revinculación enviado' : 'Código de respaldo enviado',
        detail: forRelink
            ? 'Ingresa el código recibido en ${res.correo} para generar un nuevo QR.'
            : 'Revisa tu bandeja de correo electrónico.',
      );
      if (!forRelink && res.otpAuthUri != null && res.otpAuthUri!.isNotEmpty) {
        _showQrModal(res);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _generalError = extractApiError(e).message);
    } finally {
      if (mounted) setState(() => _sendingBackup = false);
    }
  }

  void _showQrModal(LoginResponseModel data) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(LucideIcons.qrCode, color: GpColors.accent, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Configura Google Authenticator',
                style: TextStyle(
                  fontSize: 16,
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
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: GpColors.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: GpColors.accent.withValues(alpha: 0.4)),
                ),
                child: Text(
                  'Cuenta: ${data.correo} (${data.rol == 'ADMIN' ? 'Administrador' : 'Personal'})',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ctx.gpForeground,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Escanea este código QR o ábrelo directamente en Google Authenticator (distingue dominio y rol automáticamente).',
                style: TextStyle(fontSize: 12.5, color: ctx.gpMuted),
              ),
              const SizedBox(height: 14),
              if (data.otpAuthUri != null && data.otpAuthUri!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: QrImageView(
                    data: data.otpAuthUri!,
                    size: 180,
                    backgroundColor: Colors.white,
                  ),
                ),
              if (data.secretManual != null && data.secretManual!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: ctx.gpSurfaceSecondary,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: ctx.gpBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Clave manual',
                              style: TextStyle(
                                  fontSize: 10.5, color: ctx.gpMuted),
                            ),
                            SelectableText(
                              data.secretManual!,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.copy, size: 18),
                        onPressed: () {
                          Clipboard.setData(
                              ClipboardData(text: data.secretManual!));
                          GpToast.success(ctx, 'Clave copiada');
                        },
                      ),
                    ],
                  ),
                ),
              ],
              if (data.otpAuthUri != null && data.otpAuthUri!.isNotEmpty) ...[
                const SizedBox(height: 12),
                GpButton(
                  label: 'Abrir en Google Authenticator',
                  icon: LucideIcons.externalLink,
                  variant: GpButtonVariant.outline,
                  fullWidth: true,
                  compact: true,
                  onPressed: () async {
                    final uri = Uri.parse(data.otpAuthUri!);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(uri, mode: LaunchMode.externalApplication);
                    } else if (ctx.mounted) {
                      GpToast.warning(
                        ctx,
                        'Copia la clave manual',
                        detail: 'No se encontró una app Authenticator instalada.',
                      );
                    }
                  },
                ),
              ],
            ],
          ),
        ),
        actions: [
          GpButton(
            label: 'Listo',
            compact: true,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<ThemeProvider>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            const GpBrandLogo(size: 40),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'GestoPago',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: context.gpForeground,
                                    ),
                                  ),
                                  Text(
                                    'Plataforma Financiera Móvil',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        fontSize: 11.5, color: context.gpMuted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.outlined(
                        onPressed: () => themeProv.toggle(),
                        icon: Icon(
                          themeProv.isDark
                              ? LucideIcons.sun
                              : LucideIcons.moon,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Iniciar sesión',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: context.gpForeground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Acceso protegido con verificación 2FA TOTP y sesión única',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: context.gpMuted),
                  ),
                  const SizedBox(height: 20),
                  GpCard(
                    padding: const EdgeInsets.all(20),
                    child: _step == 1 ? _buildStep1(context) : _buildStep2(context),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep1(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(LucideIcons.lock, size: 18, color: GpColors.accent),
            const SizedBox(width: 8),
            Text(
              'Paso 1: Credenciales',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.gpForeground,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Ingresa el correo y contraseña de tu cuenta GestoPago.',
          style: TextStyle(fontSize: 12.5, color: context.gpMuted),
        ),
        if (_sessionNoticeBanner != null) ...[
          const SizedBox(height: 12),
          GpAlert(
            type: GpAlertType.warning,
            title: 'Sesión finalizada',
            message: _sessionNoticeBanner!,
          ),
        ],
        if (_generalError != null) ...[
          const SizedBox(height: 12),
          GpAlert(type: GpAlertType.danger, message: _generalError!),
        ],
        const SizedBox(height: 16),
        TextField(
          controller: _correoCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onChanged: (_) => setState(() => _correoError = null),
          decoration: InputDecoration(
            labelText: 'Correo electrónico *',
            hintText: 'nombre@correo.com',
            errorText: _correoError,
            suffixIcon: Icon(LucideIcons.mail, size: 18, color: context.gpMuted),
          ),
        ),
        const SizedBox(height: 14),
        GpPasswordField(
          controller: _passwordCtrl,
          label: 'Contraseña *',
          errorText: _passwordError,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() => _passwordError = null),
          onSubmitted: _submitStep1,
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            TextButton(
              onPressed: () => context.go('/recuperar-password'),
              child: const Text('¿Olvidaste tu contraseña?',
                  style: TextStyle(fontSize: 12)),
            ),
            TextButton(
              onPressed: () => context.go('/reactivar-cuenta'),
              child: const Text('Reactivar cuenta',
                  style: TextStyle(fontSize: 12)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GpButton(
          label: 'Continuar a verificación 2FA',
          fullWidth: true,
          isLoading: _submitting,
          onPressed: _submitStep1,
        ),
        const Divider(height: 28),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          runSpacing: 4,
          children: [
            Text('¿No tienes cuenta?',
                style: TextStyle(fontSize: 12.5, color: context.gpMuted)),
            GestureDetector(
              onTap: () => context.go('/registro'),
              child: const Text(
                'Crear cuenta nueva',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: GpColors.accent,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStep2(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Icon(LucideIcons.shieldCheck,
                size: 18, color: GpColors.accent),
            const SizedBox(width: 8),
            Text(
              'Paso 2: Verificación 2FA',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.gpForeground,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Autenticando cuenta ${_challenge?.correo ?? _correoCtrl.text.trim()}',
          style: TextStyle(fontSize: 12, color: context.gpMuted),
        ),
        if (_sessionNoticeBanner != null) ...[
          const SizedBox(height: 12),
          GpAlert(
            type: GpAlertType.warning,
            title: 'Sesión finalizada',
            message: _sessionNoticeBanner!,
          ),
        ],
        if (_conflictBanner != null) ...[
          const SizedBox(height: 12),
          GpAlert(
            type: GpAlertType.warning,
            title: 'Conflicto de sesión única',
            message: _conflictBanner!,
          ),
        ],
        if (_pendingForceTakeover && _generalError == null) ...[
          const SizedBox(height: 12),
          const GpAlert(
            type: GpAlertType.info,
            title: 'Cierre de sesión anterior pendiente',
            message:
                'Al ingresar tu código de 6 dígitos se cerrará automáticamente la sesión en el otro dispositivo.',
          ),
        ],
        if (_generalError != null) ...[
          const SizedBox(height: 12),
          GpAlert(type: GpAlertType.danger, message: _generalError!),
        ],
        if (_relinkMode) ...[
          const SizedBox(height: 12),
          GpAlert(
            type: GpAlertType.info,
            title: 'Revinculación de Google Authenticator',
            message:
                'Ingresa el código enviado a ${_challenge?.correo ?? _correoCtrl.text.trim()} para generar un nuevo QR exclusivo de esta cuenta.',
          ),
        ],
        const SizedBox(height: 18),
        Text(
          _relinkMode
              ? 'Código temporal recibido en tu correo (6 dígitos)'
              : 'Código de 6 dígitos (Google Authenticator o respaldo por correo)',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: context.gpForeground,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: GpOtpInput(
            controller: _otpCtrl,
            errorText: _otpError,
            onChanged: (_) => setState(() => _otpError = null),
            onCompleted: (_) => _submitStep2(),
          ),
        ),
        const SizedBox(height: 18),
        GpButton(
          label: _relinkMode
              ? 'Validar código y generar QR'
              : 'Verificar e iniciar sesión',
          fullWidth: true,
          isLoading: _submitting,
          onPressed: () => _submitStep2(),
        ),
        const SizedBox(height: 12),
        if (_challenge?.otpAuthUri != null &&
            _challenge!.otpAuthUri!.isNotEmpty) ...[
          GpButton(
            label: 'Ver código QR de Authenticator',
            variant: GpButtonVariant.outline,
            icon: LucideIcons.qrCode,
            compact: true,
            fullWidth: true,
            onPressed: () => _showQrModal(_challenge!),
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: GpButton(
                label: 'Código al correo',
                variant: GpButtonVariant.outline,
                icon: LucideIcons.mail,
                compact: true,
                isLoading: _sendingBackup,
                onPressed: () => _sendBackupCode(forRelink: false),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GpButton(
                label: 'Revincular QR',
                variant: GpButtonVariant.outline,
                icon: LucideIcons.qrCode,
                compact: true,
                isLoading: _sendingBackup,
                onPressed: () => _sendBackupCode(forRelink: true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        GpButton(
          label: 'Cambiar usuario',
          variant: GpButtonVariant.ghost,
          compact: true,
          fullWidth: true,
          onPressed: () => setState(() {
            _step = 1;
            _challenge = null;
            _relinkMode = false;
            _pendingForceTakeover = false;
            _conflictBanner = null;
            _generalError = null;
            _otpError = null;
            _otpCtrl.clear();
          }),
        ),
      ],
    );
  }
}

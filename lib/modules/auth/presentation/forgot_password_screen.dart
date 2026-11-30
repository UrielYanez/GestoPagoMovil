import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../shared/widgets/gp_alert.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_otp_input.dart';
import '../../../shared/widgets/gp_password_field.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../data/auth_api.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _correoCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  int _step = 1;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _correoCtrl.dispose();
    _codeCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final err = GpValidators.validateEmail(_correoCtrl.text);
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final msg = await context
          .read<AuthApi>()
          .requestPasswordRecovery(_correoCtrl.text.trim());
      if (!mounted) return;
      GpToast.success(context, 'Código enviado', detail: msg);
      setState(() => _step = 2);
    } catch (e) {
      if (mounted) setState(() => _error = extractApiError(e).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _reset() async {
    final otpErr = GpValidators.validateOtp6(_codeCtrl.text, label: 'código');
    final passErr = GpValidators.validatePassword(_passCtrl.text);
    if (otpErr != null || passErr != null) {
      setState(() => _error = otpErr ?? passErr);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final msg = await context.read<AuthApi>().resetPassword(
            correo: _correoCtrl.text.trim(),
            codigo: _codeCtrl.text.trim(),
            nuevaPassword: _passCtrl.text,
          );
      if (!mounted) return;
      GpToast.success(context, 'Contraseña actualizada', detail: msg);
      context.go('/login');
    } catch (e) {
      if (mounted) setState(() => _error = extractApiError(e).message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: () => context.go('/login'),
        ),
        title: const Text('Recuperar contraseña'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: GpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _step == 1
                      ? 'Paso 1: Solicitar código de verificación'
                      : 'Paso 2: Código OTP y nueva contraseña',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: context.gpForeground,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _step == 1
                      ? 'Ingresa tu correo registrado para enviarte un código temporal.'
                      : 'Ingresa el código de 6 dígitos enviado a ${_correoCtrl.text.trim()} y tu nueva contraseña.',
                  style: TextStyle(fontSize: 12.5, color: context.gpMuted),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  GpAlert(type: GpAlertType.danger, message: _error!),
                ],
                const SizedBox(height: 16),
                if (_step == 1) ...[
                  TextField(
                    controller: _correoCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico *',
                    ),
                  ),
                  const SizedBox(height: 16),
                  GpButton(
                    label: 'Enviar código de recuperación',
                    fullWidth: true,
                    isLoading: _submitting,
                    onPressed: _sendCode,
                  ),
                ] else ...[
                  Center(child: GpOtpInput(controller: _codeCtrl)),
                  const SizedBox(height: 16),
                  GpPasswordField(
                    controller: _passCtrl,
                    label: 'Nueva contraseña *',
                  ),
                  const SizedBox(height: 16),
                  GpButton(
                    label: 'Restablecer contraseña',
                    fullWidth: true,
                    isLoading: _submitting,
                    onPressed: _reset,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

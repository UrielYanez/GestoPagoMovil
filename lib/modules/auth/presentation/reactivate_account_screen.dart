import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../shared/widgets/gp_alert.dart';
import '../../../shared/widgets/gp_button.dart';
import '../../../shared/widgets/gp_card.dart';
import '../../../shared/widgets/gp_password_field.dart';
import '../../../shared/widgets/gp_toast.dart';
import '../data/auth_api.dart';

class ReactivateAccountScreen extends StatefulWidget {
  const ReactivateAccountScreen({super.key});

  @override
  State<ReactivateAccountScreen> createState() =>
      _ReactivateAccountScreenState();
}

class _ReactivateAccountScreenState extends State<ReactivateAccountScreen> {
  final _correoCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _curpCtrl = TextEditingController();
  final _rfcCtrl = TextEditingController();
  final _fechaCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _correoCtrl.dispose();
    _passCtrl.dispose();
    _curpCtrl.dispose();
    _rfcCtrl.dispose();
    _fechaCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final err = GpValidators.validateEmail(_correoCtrl.text) ??
        (_passCtrl.text.isEmpty ? 'Ingresa tu contraseña.' : null) ??
        GpValidators.validateCurp(_curpCtrl.text) ??
        GpValidators.validateRfc(_rfcCtrl.text) ??
        GpValidators.validateBirthDateAdult(_fechaCtrl.text);

    if (err != null) {
      setState(() => _error = err);
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final msg = await context.read<AuthApi>().reactivateAccount(
            correo: _correoCtrl.text.trim(),
            password: _passCtrl.text,
            curp: _curpCtrl.text.trim().toUpperCase(),
            rfc: _rfcCtrl.text.trim().toUpperCase(),
            fechaNacimiento: _fechaCtrl.text.trim(),
          );
      if (!mounted) return;
      GpToast.success(context, 'Cuenta reactivada', detail: msg);
      context.go('/login');
    } catch (e) {
      if (mounted) setState(() => _error = extractApiError(e).message);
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
      _fechaCtrl.text =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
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
        title: const Text('Reactivar cuenta'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: GpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Valida tu identidad oficial para reactivar tu cuenta.',
                  style: TextStyle(fontSize: 13, color: context.gpMuted),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  GpAlert(type: GpAlertType.danger, message: _error!),
                ],
                const SizedBox(height: 14),
                TextField(
                  controller: _correoCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Correo *'),
                ),
                const SizedBox(height: 12),
                GpPasswordField(controller: _passCtrl, label: 'Contraseña *'),
                const SizedBox(height: 12),
                TextField(
                  controller: _curpCtrl,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [LengthLimitingTextInputFormatter(18)],
                  decoration: const InputDecoration(labelText: 'CURP *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _rfcCtrl,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [LengthLimitingTextInputFormatter(13)],
                  decoration: const InputDecoration(labelText: 'RFC *'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _fechaCtrl,
                  readOnly: true,
                  onTap: _pickBirthDate,
                  decoration: const InputDecoration(
                    labelText: 'Fecha de nacimiento *',
                    suffixIcon: Icon(LucideIcons.calendar, size: 18),
                  ),
                ),
                const SizedBox(height: 18),
                GpButton(
                  label: 'Reactivar mi cuenta',
                  fullWidth: true,
                  isLoading: _submitting,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/theme/gp_theme.dart';
import 'gp_brand_header.dart';
import 'gp_button.dart';
import 'gp_card.dart';

class BiometricLockOverlay extends StatefulWidget {
  const BiometricLockOverlay({super.key});

  @override
  State<BiometricLockOverlay> createState() => _BiometricLockOverlayState();
}

class _BiometricLockOverlayState extends State<BiometricLockOverlay> {
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _triggerUnlock());
  }

  Future<void> _triggerUnlock() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      await context.read<AuthProvider>().unlockWithBiometrics();
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Material(
      color: context.gpBackground,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: GpCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GpBrandLogo(size: 56),
                  const SizedBox(height: 16),
                  Text(
                    'Sesión protegida',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: context.gpForeground,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Verifica tu huella, rostro o PIN del dispositivo para continuar como ${auth.session?.correo ?? ''}.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: context.gpMuted),
                  ),
                  const SizedBox(height: 22),
                  GpButton(
                    label: 'Desbloquear ahora',
                    icon: LucideIcons.fingerprintPattern,
                    fullWidth: true,
                    isLoading: _checking,
                    onPressed: _triggerUnlock,
                  ),
                  const SizedBox(height: 10),
                  GpButton(
                    label: 'Cerrar sesión',
                    variant: GpButtonVariant.ghost,
                    icon: LucideIcons.logOut,
                    fullWidth: true,
                    onPressed: () => auth.logout(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/theme/gp_colors.dart';
import '../../core/theme/gp_theme.dart';
import 'gp_button.dart';
import 'gp_card.dart';

class NotFoundScreen extends StatelessWidget {
  final String routeLocation;

  const NotFoundScreen({super.key, required this.routeLocation});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: GpCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: GpColors.accent.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'ERROR 404',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Icon(
                    LucideIcons.compass,
                    size: 48,
                    color: GpColors.accent,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Página no encontrada',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: context.gpForeground,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'La ruta "$routeLocation" no existe o no tienes acceso.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: context.gpMuted),
                  ),
                  const SizedBox(height: 20),
                  GpButton(
                    label: auth.isAuthenticated
                        ? 'Volver al inicio'
                        : 'Ir a iniciar sesión',
                    icon: LucideIcons.arrowLeft,
                    fullWidth: true,
                    onPressed: () {
                      if (auth.isAuthenticated) {
                        context.go(auth.isAdmin ? '/admin' : '/dashboard');
                      } else {
                        context.go('/login');
                      }
                    },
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

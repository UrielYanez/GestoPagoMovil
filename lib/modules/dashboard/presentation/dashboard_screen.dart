import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../../core/auth/auth_provider.dart';
import '../../../core/theme/gp_colors.dart';
import '../../../core/theme/gp_theme.dart';
import '../../../shared/utils/formatters.dart';
import '../../../shared/widgets/gp_card.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final session = auth.session;

    return RefreshIndicator(
      onRefresh: () => auth.refreshSession(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Hola, ${session?.nombreCliente?.isNotEmpty == true ? session!.nombreCliente : 'Cliente'}',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: context.gpForeground,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Resumen financiero · ${GpFormatters.accountTypeLabel(session?.rol)}',
            style: TextStyle(fontSize: 13, color: context.gpMuted),
          ),
          const SizedBox(height: 16),
          GpCard(
            backgroundColor: GpColors.accentForeground,
            borderColor: GpColors.accent.withValues(alpha: 0.45),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SALDO DISPONIBLE',
                      style: TextStyle(
                        color: GpColors.lightBorder,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: GpColors.accent.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        session?.numeroCuentaPrincipal ?? 'Sin cuenta',
                        style: const TextStyle(
                          color: GpColors.accent,
                          fontFamily: 'monospace',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  GpFormatters.currency(session?.saldoDisponible ?? 0),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Sesión única protegida con 2FA TOTP',
                  style: TextStyle(
                    color: GpColors.lightBorder,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Accesos rápidos',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: context.gpForeground,
            ),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.38,
            children: [
              _quickTile(
                context,
                icon: LucideIcons.layoutGrid,
                title: 'Catálogo',
                subtitle: 'Recargas y servicios',
                onTap: () => context.go('/catalogo'),
              ),
              _quickTile(
                context,
                icon: LucideIcons.shoppingCart,
                title: 'Carrito y pagos',
                subtitle: 'Lote con TOTP',
                onTap: () => context.go('/pagar'),
              ),
              _quickTile(
                context,
                icon: LucideIcons.wallet,
                title: 'Mis cuentas',
                subtitle: 'Saldos y abonos',
                onTap: () => context.go('/cuentas'),
              ),
              _quickTile(
                context,
                icon: LucideIcons.arrowDownToLine,
                title: 'Depósitos',
                subtitle: 'Historial y PDF',
                onTap: () => context.go('/depositos'),
              ),
              _quickTile(
                context,
                icon: LucideIcons.history,
                title: 'Historial',
                subtitle: 'Comprobantes y conciliar',
                onTap: () => context.go('/historial'),
              ),
              _quickTile(
                context,
                icon: LucideIcons.user,
                title: 'Mi perfil',
                subtitle: 'Datos y biometría',
                onTap: () => context.go('/perfil'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: GpCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: GpColors.accent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: GpColors.accentForeground),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: context.gpForeground,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: context.gpMuted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

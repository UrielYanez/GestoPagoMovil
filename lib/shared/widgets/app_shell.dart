import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/theme/gp_colors.dart';
import '../../core/theme/gp_theme.dart';
import '../../core/theme/theme_provider.dart';
import '../utils/formatters.dart';
import 'gp_brand_header.dart';

class AppShell extends StatelessWidget {
  final Widget child;
  final String location;
  final int cartBadgeCount;

  const AppShell({
    super.key,
    required this.child,
    required this.location,
    this.cartBadgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final themeProv = context.watch<ThemeProvider>();
    final isAdmin = auth.isAdmin;

    final destinations = isAdmin
        ? const [
            _NavItem('/admin', 'Resumen', LucideIcons.layoutDashboard),
            _NavItem('/admin/clientes', 'Clientes', LucideIcons.users),
            _NavItem('/admin/productos', 'Catálogo', LucideIcons.package),
            _NavItem('/admin/transacciones', 'Movimientos', LucideIcons.arrowLeftRight),
            _NavItem('/perfil', 'Perfil', LucideIcons.user),
          ]
        : const [
            _NavItem('/dashboard', 'Inicio', LucideIcons.layoutDashboard),
            _NavItem('/cuentas', 'Cuentas', LucideIcons.wallet),
            _NavItem('/catalogo', 'Catálogo', LucideIcons.layoutGrid),
            _NavItem('/pagar', 'Carrito', LucideIcons.shoppingCart),
            _NavItem('/historial', 'Historial', LucideIcons.history),
          ];

    var currentIndex = destinations.indexWhere(
      (d) => location == d.path || (d.path != '/admin' && location.startsWith('${d.path}/')),
    );
    if (currentIndex < 0) currentIndex = 0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 12,
        title: const Row(
          children: [
            GpBrandLogo(size: 32),
            SizedBox(width: 10),
            Text('GestoPago'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: themeProv.isDark ? 'Tema claro' : 'Tema oscuro',
            icon: Icon(
              themeProv.isDark ? LucideIcons.sun : LucideIcons.moon,
              size: 19,
            ),
            onPressed: () => themeProv.toggle(),
          ),
          IconButton(
            tooltip: 'Mi perfil',
            icon: const Icon(LucideIcons.user, size: 19),
            onPressed: () => context.go('/perfil'),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.gpSurfaceSecondary,
                  border: Border(bottom: BorderSide(color: context.gpBorder)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const GpBrandLogo(size: 40),
                    const SizedBox(height: 10),
                    Text(
                      auth.session?.nombreCliente?.isNotEmpty == true
                          ? auth.session!.nombreCliente!
                          : (auth.session?.correo ?? ''),
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: context.gpForeground,
                      ),
                    ),
                    Text(
                      GpFormatters.accountTypeLabel(auth.session?.rol),
                      style: TextStyle(fontSize: 12, color: context.gpMuted),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: isAdmin
                      ? [
                          _drawerTile(context, '/admin', 'Resumen global', LucideIcons.layoutDashboard),
                          _drawerTile(context, '/admin/clientes', 'Clientes', LucideIcons.users),
                          _drawerTile(context, '/admin/usuarios', 'Usuarios y roles', LucideIcons.userCog),
                          _drawerTile(context, '/admin/cuentas', 'Cuentas bancarias', LucideIcons.wallet),
                          _drawerTile(context, '/admin/productos', 'Catálogo', LucideIcons.package),
                          _drawerTile(context, '/admin/transacciones', 'Transacciones', LucideIcons.arrowLeftRight),
                          const Divider(),
                          _drawerTile(context, '/perfil', 'Mi perfil', LucideIcons.user),
                        ]
                      : [
                          _drawerTile(context, '/dashboard', 'Inicio', LucideIcons.layoutDashboard),
                          _drawerTile(context, '/cuentas', 'Mis cuentas', LucideIcons.wallet),
                          _drawerTile(context, '/depositos', 'Historial de depósitos', LucideIcons.arrowDownToLine),
                          _drawerTile(context, '/catalogo', 'Catálogo de productos', LucideIcons.layoutGrid),
                          _drawerTile(context, '/pagar', 'Carrito y pagos', LucideIcons.shoppingCart,
                              badge: cartBadgeCount),
                          _drawerTile(context, '/historial', 'Historial y conciliación', LucideIcons.history),
                          const Divider(),
                          _drawerTile(context, '/perfil', 'Mi perfil', LucideIcons.user),
                        ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  leading: const Icon(LucideIcons.logOut, color: GpColors.danger),
                  title: const Text(
                    'Cerrar sesión',
                    style: TextStyle(
                      color: GpColors.danger,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () async {
                    Navigator.of(context).pop();
                    await auth.logout();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (idx) => context.go(destinations[idx].path),
        destinations: destinations.map((d) {
          Widget iconWidget = Icon(d.icon, size: 20);
          if (d.path == '/pagar' && cartBadgeCount > 0) {
            iconWidget = Badge.count(
              count: cartBadgeCount,
              backgroundColor: GpColors.accent,
              textColor: GpColors.accentForeground,
              child: iconWidget,
            );
          }
          return NavigationDestination(
            icon: iconWidget,
            label: d.label,
          );
        }).toList(),
      ),
    );
  }

  Widget _drawerTile(
    BuildContext context,
    String path,
    String title,
    IconData icon, {
    int badge = 0,
  }) {
    final active = location == path;
    return ListTile(
      selected: active,
      selectedTileColor: GpColors.accent.withValues(alpha: 0.16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(
        icon,
        size: 19,
        color: active ? GpColors.accentForeground : context.gpMuted,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          color: context.gpForeground,
        ),
      ),
      trailing: badge > 0
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: GpColors.accent,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '$badge',
                style: const TextStyle(
                  color: GpColors.accentForeground,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            )
          : null,
      onTap: () {
        Navigator.of(context).pop();
        context.go(path);
      },
    );
  }
}

class _NavItem {
  final String path;
  final String label;
  final IconData icon;
  const _NavItem(this.path, this.label, this.icon);
}

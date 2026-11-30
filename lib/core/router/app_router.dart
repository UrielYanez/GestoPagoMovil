import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../cart/cart_provider.dart';
import '../../modules/accounts/presentation/accounts_screen.dart';
import '../../modules/accounts/presentation/deposits_history_screen.dart';
import '../../modules/admin/presentation/admin_accounts_screen.dart';
import '../../modules/admin/presentation/admin_clients_screen.dart';
import '../../modules/admin/presentation/admin_dashboard_screen.dart';
import '../../modules/admin/presentation/admin_products_screen.dart';
import '../../modules/admin/presentation/admin_transactions_screen.dart';
import '../../modules/admin/presentation/admin_users_screen.dart';
import '../../modules/auth/presentation/forgot_password_screen.dart';
import '../../modules/auth/presentation/login_screen.dart';
import '../../modules/auth/presentation/reactivate_account_screen.dart';
import '../../modules/auth/presentation/register_screen.dart';
import '../../modules/catalog/presentation/catalog_screen.dart';
import '../../modules/dashboard/presentation/dashboard_screen.dart';
import '../../modules/history/presentation/history_screen.dart';
import '../../modules/payments/presentation/cart_checkout_screen.dart';
import '../../modules/profile/presentation/profile_screen.dart';
import '../../shared/widgets/app_shell.dart';
import '../../shared/widgets/gp_loading_view.dart';
import '../../shared/widgets/not_found_screen.dart';
import '../auth/auth_provider.dart';

class AppRouter {
  static const _publicRoutes = {
    '/login',
    '/registro',
    '/recuperar-password',
    '/reactivar-cuenta',
  };

  static GoRouter create(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/login',
      refreshListenable: authProvider,
      redirect: (context, state) {
        final loc = state.matchedLocation;
        if (authProvider.isLoading) {
          return loc == '/loading' ? null : '/loading';
        }

        final isAuth = authProvider.isAuthenticated;
        final isPublic = _publicRoutes.contains(loc);

        if (!isAuth) {
          if (loc == '/loading') return '/login';
          if (!isPublic) return '/login';
          return null;
        }

        if (loc == '/loading' || isPublic || loc == '/') {
          return authProvider.isAdmin ? '/admin' : '/dashboard';
        }

        if (loc.startsWith('/admin') && !authProvider.isAdmin) {
          return '/dashboard';
        }
        return null;
      },
      errorBuilder: (context, state) =>
          NotFoundScreen(routeLocation: state.uri.toString()),
      routes: [
        GoRoute(
          path: '/loading',
          builder: (_, _) => const Scaffold(
            body: GpLoadingView(message: 'Verificando sesión...'),
          ),
        ),
        GoRoute(
          path: '/login',
          builder: (_, _) => const LoginScreen(),
        ),
        GoRoute(
          path: '/registro',
          builder: (_, _) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/recuperar-password',
          builder: (_, _) => const ForgotPasswordScreen(),
        ),
        GoRoute(
          path: '/reactivar-cuenta',
          builder: (_, _) => const ReactivateAccountScreen(),
        ),
        ShellRoute(
          builder: (context, state, child) => AppShell(
            location: state.matchedLocation,
            cartBadgeCount: context.watch<CartProvider>().totalItemsCount,
            child: child,
          ),
          routes: [
            GoRoute(
              path: '/dashboard',
              builder: (_, _) => const DashboardScreen(),
            ),
            GoRoute(
              path: '/perfil',
              builder: (_, _) => const ProfileScreen(),
            ),
            GoRoute(
              path: '/cuentas',
              builder: (_, _) => const AccountsScreen(),
            ),
            GoRoute(
              path: '/depositos',
              builder: (_, _) => const DepositsHistoryScreen(),
            ),
            GoRoute(
              path: '/catalogo',
              builder: (_, _) => const CatalogScreen(),
            ),
            GoRoute(
              path: '/pagar',
              builder: (_, _) => const CartCheckoutScreen(),
            ),
            GoRoute(
              path: '/historial',
              builder: (_, _) => const HistoryScreen(),
            ),
            GoRoute(
              path: '/admin',
              builder: (_, _) => const AdminDashboardScreen(),
            ),
            GoRoute(
              path: '/admin/clientes',
              builder: (_, _) => const AdminClientsScreen(),
            ),
            GoRoute(
              path: '/admin/usuarios',
              builder: (_, _) => const AdminUsersScreen(),
            ),
            GoRoute(
              path: '/admin/cuentas',
              builder: (_, _) => const AdminAccountsScreen(),
            ),
            GoRoute(
              path: '/admin/productos',
              builder: (_, _) => const AdminProductsScreen(),
            ),
            GoRoute(
              path: '/admin/transacciones',
              builder: (_, _) => const AdminTransactionsScreen(),
            ),
          ],
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'core/auth/auth_provider.dart';
import 'core/cart/cart_provider.dart';
import 'core/network/api_client.dart';
import 'core/router/app_router.dart';
import 'core/security/biometric_service.dart';
import 'core/storage/secure_storage_service.dart';
import 'core/theme/gp_theme.dart';
import 'core/theme/theme_provider.dart';
import 'modules/accounts/data/accounts_api.dart';
import 'modules/admin/data/admin_api.dart';
import 'modules/auth/data/auth_api.dart';
import 'modules/catalog/data/catalog_api.dart';
import 'modules/history/data/history_api.dart';
import 'modules/payments/data/cart_api.dart';
import 'modules/payments/data/payments_api.dart';
import 'modules/profile/data/profile_api.dart';
import 'shared/widgets/biometric_lock_overlay.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(const GestoPagoApp());
}

class GestoPagoApp extends StatefulWidget {
  final ApiClient? apiClient;
  final SecureStorageService? secureStorage;
  final BiometricService? biometricService;
  final bool autoInitialize;

  const GestoPagoApp({
    super.key,
    this.apiClient,
    this.secureStorage,
    this.biometricService,
    this.autoInitialize = true,
  });

  @override
  State<GestoPagoApp> createState() => _GestoPagoAppState();
}

class _GestoPagoAppState extends State<GestoPagoApp>
    with WidgetsBindingObserver {
  late final ApiClient _apiClient;
  late final SecureStorageService _secureStorage;
  late final BiometricService _biometricService;
  late final ThemeProvider _themeProvider;
  late final AuthProvider _authProvider;
  late final AuthApi _authApi;
  late final ProfileApi _profileApi;
  late final AccountsApi _accountsApi;
  late final AdminApi _adminApi;
  late final HistoryApi _historyApi;
  late final CatalogApi _catalogApi;
  late final CartApi _cartApi;
  late final PaymentsApi _paymentsApi;
  late final CartProvider _cartProvider;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _apiClient = widget.apiClient ?? ApiClient();
    _secureStorage = widget.secureStorage ?? SecureStorageService();
    _biometricService = widget.biometricService ?? BiometricService();
    _themeProvider = ThemeProvider();
    _authApi = AuthApi(_apiClient);
    _profileApi = ProfileApi(_apiClient);
    _accountsApi = AccountsApi(_apiClient);
    _adminApi = AdminApi(_apiClient);
    _historyApi = HistoryApi(_apiClient);
    _catalogApi = CatalogApi(_apiClient);
    _cartApi = CartApi(_apiClient);
    _paymentsApi = PaymentsApi(_apiClient);
    _cartProvider = CartProvider(cartApi: _cartApi);
    _authProvider = AuthProvider(
      apiClient: _apiClient,
      authApi: _authApi,
      secureStorage: _secureStorage,
      biometricService: _biometricService,
    );
    _authProvider.addListener(_onAuthChanged);
    _router = AppRouter.create(_authProvider);
    if (widget.autoInitialize) {
      _themeProvider.load();
      _authProvider.initialize();
    } else {
      _authProvider.clearLocalSession();
    }
  }

  void _onAuthChanged() {
    _cartProvider.syncAuthState(_authProvider.isAuthenticated);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _authProvider.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      _authProvider.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authProvider.removeListener(_onAuthChanged);
    _router.dispose();
    _cartProvider.dispose();
    _authProvider.dispose();
    _themeProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: _apiClient),
        Provider<AuthApi>.value(value: _authApi),
        Provider<ProfileApi>.value(value: _profileApi),
        Provider<AccountsApi>.value(value: _accountsApi),
        Provider<AdminApi>.value(value: _adminApi),
        Provider<HistoryApi>.value(value: _historyApi),
        Provider<CatalogApi>.value(value: _catalogApi),
        Provider<CartApi>.value(value: _cartApi),
        Provider<PaymentsApi>.value(value: _paymentsApi),
        ChangeNotifierProvider<ThemeProvider>.value(value: _themeProvider),
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<CartProvider>.value(value: _cartProvider),
      ],
      child: Consumer2<ThemeProvider, AuthProvider>(
        builder: (context, theme, auth, _) => MaterialApp.router(
          title: 'GestoPago Móvil',
          debugShowCheckedModeBanner: false,
          theme: GpTheme.light(),
          darkTheme: GpTheme.dark(),
          themeMode: theme.mode,
          routerConfig: _router,
          builder: (context, child) {
            return Stack(
              children: [
                ?child,
                if (auth.isLocked) const BiometricLockOverlay(),
              ],
            );
          },
        ),
      ),
    );
  }
}

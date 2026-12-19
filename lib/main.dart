import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_dependencies.dart';
import 'core/error/app_error_handlers.dart';
import 'core/error/app_failure.dart';
import 'core/router/app_router.dart';
import 'core/router/app_routes.dart';
import 'core/router/auth_route_guard.dart';
import 'core/router/router_refresh_notifier.dart';
import 'core/storage/hive_storage.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/cart/data/datasources/cart_local_data_source.dart';
import 'features/cart/data/repositories/cart_repository_impl.dart';
import 'features/cart/domain/repositories/cart_repository.dart';
import 'features/cart/presentation/bloc/cart_bloc.dart';
import 'features/cart/presentation/bloc/cart_event.dart';
import 'features/cart/presentation/bloc/cart_state.dart';
import 'features/cart/presentation/pages/cart_page.dart';
import 'features/checkout/domain/entities/order_confirmation.dart';
import 'features/checkout/domain/repositories/order_repository.dart';
import 'features/checkout/presentation/bloc/checkout_bloc.dart';
import 'features/checkout/presentation/bloc/checkout_event.dart';
import 'features/checkout/presentation/bloc/checkout_state.dart';
import 'features/checkout/presentation/pages/checkout_page.dart';
import 'features/checkout/presentation/pages/order_success_page.dart';
import 'features/favorites/data/datasources/favorites_local_data_source.dart';
import 'features/favorites/data/repositories/favorites_repository_impl.dart';
import 'features/favorites/domain/repositories/favorites_repository.dart';
import 'features/favorites/presentation/bloc/favorites_bloc.dart';
import 'features/favorites/presentation/bloc/favorites_event.dart';
import 'features/favorites/presentation/bloc/favorites_state.dart';
import 'features/favorites/presentation/pages/favorites_page.dart';
import 'features/products/data/datasources/product_local_data_source.dart';
import 'features/products/domain/repositories/product_repository.dart';
import 'features/products/presentation/pages/product_detail_page.dart';
import 'features/products/presentation/pages/product_list_page.dart';
import 'features/settings/data/datasources/settings_storage.dart';
import 'features/settings/domain/entities/app_theme_mode.dart';
import 'features/settings/domain/repositories/settings_repository.dart';
import 'features/settings/presentation/app_theme_mode_mapping.dart';
import 'features/settings/presentation/cubit/settings_cubit.dart';
import 'features/settings/presentation/pages/settings_page.dart';
import 'features/settings/presentation/widgets/settings_debug_tools.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installAppErrorHandlers();
  await initializeHiveStorage();
  final cartRepository = CartRepositoryImpl(await CartLocalDataSource.open());
  final favoritesRepository = FavoritesRepositoryImpl(
    await FavoritesLocalDataSource.open(),
  );
  final settingsRepository = SettingsStorage(
    await SharedPreferences.getInstance(),
  );
  final initialThemeMode = settingsRepository.loadThemeMode();
  final dependencies = AppDependencies.create(
    productLocalDataSource: await ProductLocalDataSource.open(),
  );
  runApp(
    ShopLiteApp(
      authRepository: dependencies.authRepository,
      productRepository: dependencies.productRepository,
      cartRepository: cartRepository,
      orderRepository: dependencies.orderRepository,
      favoritesRepository: favoritesRepository,
      settingsRepository: settingsRepository,
      initialThemeMode: initialThemeMode,
      settingsDebugTools: kDebugMode
          ? SettingsDebugTools(
              faultInjection: dependencies.networkClient.faultInjection!,
            )
          : null,
    ),
  );
}

class ShopLiteApp extends StatefulWidget {
  const ShopLiteApp({
    super.key,
    required this.authRepository,
    required this.productRepository,
    required this.cartRepository,
    required this.orderRepository,
    required this.favoritesRepository,
    required this.settingsRepository,
    required this.initialThemeMode,
    this.initialLocation = AppRoutes.home,
    this.settingsDebugTools,
  });

  final AuthRepository authRepository;
  final ProductRepository productRepository;
  final CartRepository cartRepository;
  final OrderRepository orderRepository;
  final FavoritesRepository favoritesRepository;
  final SettingsRepository settingsRepository;
  final AppThemeMode initialThemeMode;
  final String initialLocation;
  final Widget? settingsDebugTools;

  @override
  State<ShopLiteApp> createState() => _ShopLiteAppState();
}

class _ShopLiteAppState extends State<ShopLiteApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final AuthBloc _authBloc;
  late final CartBloc _cartBloc;
  late final CheckoutBloc _checkoutBloc;
  late final FavoritesBloc _favoritesBloc;
  late final SettingsCubit _settingsCubit;
  late final RouterRefreshNotifier _routerRefresh;
  late final GoRouter _router;

  OrderConfirmation? get _recentOrder {
    final checkout = _checkoutBloc.state;
    return checkout.userId == _authBloc.state.user?.id
        ? checkout.confirmation
        : null;
  }

  @override
  void initState() {
    super.initState();
    _authBloc = AuthBloc(repository: widget.authRepository);
    _cartBloc = CartBloc(repository: widget.cartRepository);
    _checkoutBloc = CheckoutBloc(repository: widget.orderRepository);
    _favoritesBloc = FavoritesBloc(repository: widget.favoritesRepository);
    _settingsCubit = SettingsCubit(
      repository: widget.settingsRepository,
      initialMode: widget.initialThemeMode,
    );
    _routerRefresh = RouterRefreshNotifier(_authBloc.stream);
    _router = createAppRouter(
      authStatus: () {
        final state = _authBloc.state;
        if (state.status == AuthStatus.unknown) return RouteAuthStatus.unknown;
        return state.user == null
            ? RouteAuthStatus.unauthenticated
            : RouteAuthStatus.authenticated;
      },
      refreshListenable: _routerRefresh,
      homeBuilder: (context, state) => ProductListPage(
        repository: widget.productRepository,
        onOpenProductLink: kDebugMode
            ? () => context.go(AppRoutes.productPath(7001))
            : null,
        onOpenShowcase: kDebugMode
            ? () => context.push(AppRoutes.showcase)
            : null,
      ),
      productDetailBuilder: (context, id) => ProductDetailPage(
        key: ValueKey(id),
        id: id,
        repository: widget.productRepository,
      ),
      cartBuilder: (context, state) => const CartPage(),
      checkoutBuilder: (context, state) => const CheckoutPage(),
      hasRecentOrder: () => _recentOrder != null,
      orderSuccessBuilder: (context, state) {
        final confirmation = _recentOrder;
        return confirmation == null
            ? const SizedBox.shrink()
            : OrderSuccessPage(confirmation: confirmation);
      },
      favoritesBuilder: (context, state) => const FavoritesPage(),
      settingsBuilder: (context, state) => SettingsPage(
        onLogout: () => context.read<AuthBloc>().add(const LogoutRequested()),
        debugTools: kDebugMode ? widget.settingsDebugTools : null,
      ),
      loginBuilder: (context, state) => const LoginPage(),
      initialLocation: widget.initialLocation,
    );
    _authBloc.add(const AuthStarted());
    _cartBloc.add(const CartStarted());
    _favoritesBloc.add(const FavoritesStarted());
  }

  @override
  void dispose() {
    _router.dispose();
    _routerRefresh.dispose();
    unawaited(_authBloc.close());
    unawaited(_cartBloc.close());
    unawaited(_checkoutBloc.close());
    unawaited(_favoritesBloc.close());
    unawaited(_settingsCubit.close());
    super.dispose();
  }

  void _showFailure(AppFailure failure) {
    _messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(failure.message)));
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authBloc),
        BlocProvider.value(value: _cartBloc),
        BlocProvider.value(value: _checkoutBloc),
        BlocProvider.value(value: _favoritesBloc),
        BlocProvider.value(value: _settingsCubit),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<AuthBloc, AuthState>(
            listenWhen: (previous, current) =>
                (current.failure != null &&
                    (previous.status == AuthStatus.unknown ||
                        current.user != null) &&
                    previous.failure != current.failure) ||
                (current.failure == null && previous.user != current.user),
            listener: (context, state) {
              if (state.failure == null) {
                if (state.user == null) {
                  _checkoutBloc.add(const CheckoutStarted());
                }
                _messengerKey.currentState?.hideCurrentSnackBar();
                return;
              }
              // A startup redirect may still be replacing splash with login.
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || _authBloc.state.failure != state.failure) {
                  return;
                }
                _showFailure(state.failure!);
              });
            },
          ),
          BlocListener<CartBloc, CartState>(
            listenWhen: (_, current) =>
                current.status == CartStatus.ready && current.failure != null,
            listener: (context, state) {
              if (_checkoutBloc.state.status == CheckoutStatus.success &&
                  _router.routeInformationProvider.value.uri.path ==
                      AppRoutes.checkout) {
                // Checkout shows its own recovery action for a saved order.
                return;
              }
              _showFailure(state.failure!);
            },
          ),
          BlocListener<FavoritesBloc, FavoritesState>(
            listenWhen: (_, current) =>
                current.status == FavoritesStatus.ready &&
                current.failure != null,
            listener: (context, state) => _showFailure(state.failure!),
          ),
        ],
        child: BlocSelector<SettingsCubit, SettingsState, AppThemeMode>(
          selector: (state) => state.mode,
          builder: (context, mode) => MaterialApp.router(
            title: 'ShopLite',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: _messengerKey,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: mode.flutterThemeMode,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}

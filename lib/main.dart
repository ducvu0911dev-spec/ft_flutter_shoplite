import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'app_dependencies.dart';
import 'core/router/app_router.dart';
import 'core/router/app_routes.dart';
import 'core/router/auth_route_guard.dart';
import 'core/router/router_refresh_notifier.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/cart/presentation/bloc/cart_bloc.dart';
import 'features/cart/presentation/pages/cart_page.dart';
import 'features/products/domain/repositories/product_repository.dart';
import 'features/products/presentation/pages/product_detail_page.dart';
import 'features/products/presentation/pages/product_list_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final dependencies = AppDependencies.create();
  runApp(
    ShopLiteApp(
      authRepository: dependencies.authRepository,
      productRepository: dependencies.productRepository,
    ),
  );
}

class ShopLiteApp extends StatefulWidget {
  const ShopLiteApp({
    super.key,
    required this.authRepository,
    required this.productRepository,
    this.initialLocation = AppRoutes.home,
  });

  final AuthRepository authRepository;
  final ProductRepository productRepository;
  final String initialLocation;

  @override
  State<ShopLiteApp> createState() => _ShopLiteAppState();
}

class _ShopLiteAppState extends State<ShopLiteApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final AuthBloc _authBloc;
  late final RouterRefreshNotifier _routerRefresh;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _authBloc = AuthBloc(repository: widget.authRepository);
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
        onLogout: () => context.read<AuthBloc>().add(const LogoutRequested()),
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
      loginBuilder: (context, state) => const LoginPage(),
      initialLocation: widget.initialLocation,
    );
    _authBloc.add(const AuthStarted());
  }

  @override
  void dispose() {
    _router.dispose();
    _routerRefresh.dispose();
    unawaited(_authBloc.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authBloc),
        BlocProvider(create: (_) => CartBloc()),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            (current.failure != null &&
                (previous.status == AuthStatus.unknown ||
                    current.user != null) &&
                previous.failure != current.failure) ||
            (current.failure == null && previous.user != current.user),
        listener: (context, state) {
          if (state.failure == null) {
            _messengerKey.currentState?.hideCurrentSnackBar();
            return;
          }
          // A startup redirect may still be replacing splash with login.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || _authBloc.state.failure != state.failure) return;
            _messengerKey.currentState
              ?..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.failure!.message)));
          });
        },
        child: MaterialApp.router(
          title: 'ShopLite',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: _messengerKey,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.system,
          routerConfig: _router,
        ),
      ),
    );
  }
}

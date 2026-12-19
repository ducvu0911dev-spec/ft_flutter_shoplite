import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../error/app_failure.dart';
import '../widgets/app_button.dart';
import '../widgets/error_view.dart';
import '../widgets/splash_page.dart';
import '../widgets/widget_showcase_page.dart';
import 'app_routes.dart';
import 'auth_route_guard.dart';

GoRouter createAppRouter({
  required RouteAuthStatus Function() authStatus,
  required Listenable refreshListenable,
  required GoRouterWidgetBuilder homeBuilder,
  required GoRouterWidgetBuilder loginBuilder,
  required GoRouterWidgetBuilder cartBuilder,
  required GoRouterWidgetBuilder checkoutBuilder,
  required GoRouterWidgetBuilder orderSuccessBuilder,
  required bool Function() hasRecentOrder,
  required GoRouterWidgetBuilder favoritesBuilder,
  required GoRouterWidgetBuilder settingsBuilder,
  required Widget Function(BuildContext context, int id) productDetailBuilder,
  String initialLocation = AppRoutes.home,
}) {
  // Pushed routes remain directly addressable.
  GoRouter.optionURLReflectsImperativeAPIs = true;
  Uri? linkDuringRestore;
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (context, state) {
      final status = authStatus();
      final path = state.uri.path;
      if (status == RouteAuthStatus.unknown &&
          (path == AppRoutes.cart ||
              path == AppRoutes.checkout ||
              path == AppRoutes.favorites ||
              path == AppRoutes.settings ||
              state.pathParameters.containsKey('id'))) {
        linkDuringRestore = state.uri;
      }
      if (status != RouteAuthStatus.unknown) {
        final pendingLink = linkDuringRestore;
        linkDuringRestore = null;
        if (status == RouteAuthStatus.authenticated &&
            path == AppRoutes.splash &&
            pendingLink != null) {
          return pendingLink.toString();
        }
      }
      return authRedirect(status, path);
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: homeBuilder,
        routes: [
          GoRoute(path: AppRoutes.cartSegment, builder: cartBuilder),
          GoRoute(path: AppRoutes.checkoutSegment, builder: checkoutBuilder),
          GoRoute(
            path: AppRoutes.orderSuccessSegment,
            redirect: (context, state) =>
                hasRecentOrder() ? null : AppRoutes.home,
            builder: orderSuccessBuilder,
          ),
          GoRoute(path: AppRoutes.favoritesSegment, builder: favoritesBuilder),
          GoRoute(path: AppRoutes.settingsSegment, builder: settingsBuilder),
          GoRoute(
            path: AppRoutes.productDetail,
            builder: (context, state) {
              final id = int.tryParse(state.pathParameters['id'] ?? '');
              if (id == null || id <= 0) {
                return Scaffold(
                  appBar: AppBar(title: const Text('Product details')),
                  body: const ErrorView.fromFailure(
                    InvalidProductLinkFailure(),
                  ),
                );
              }
              return productDetailBuilder(context, id);
            },
          ),
        ],
      ),
      GoRoute(path: AppRoutes.login, builder: loginBuilder),
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.showcase,
          builder: (context, state) => const WidgetShowcasePage(),
        ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: Column(
        children: [
          const Expanded(child: ErrorView.fromFailure(PageNotFoundFailure())),
          Padding(
            padding: const EdgeInsets.all(24),
            child: AppButton(
              label: 'Back to home',
              onPressed: () => context.go(AppRoutes.home),
            ),
          ),
        ],
      ),
    ),
  );
}

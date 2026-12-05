import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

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
  String initialLocation = AppRoutes.home,
}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (context, state) => authRedirect(authStatus(), state.uri.path),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(path: AppRoutes.home, builder: homeBuilder),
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
          const Expanded(
            child: ErrorView(
              message: 'The page you requested could not be found.',
            ),
          ),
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

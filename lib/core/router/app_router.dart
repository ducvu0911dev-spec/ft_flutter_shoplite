import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../widgets/app_button.dart';
import '../widgets/error_view.dart';
import '../widgets/placeholder_home_screen.dart';
import '../widgets/placeholder_login_screen.dart';
import '../widgets/widget_showcase_page.dart';
import 'app_routes.dart';

GoRouter createAppRouter({String initialLocation = AppRoutes.home}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const PlaceholderHomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const PlaceholderLoginScreen(),
      ),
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

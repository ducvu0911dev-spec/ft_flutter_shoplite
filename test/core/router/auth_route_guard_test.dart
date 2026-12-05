import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/router/app_routes.dart';
import 'package:shoplite/core/router/auth_route_guard.dart';
import 'package:shoplite/core/router/router_refresh_notifier.dart';

void main() {
  test(
    'guard redirects unknown, unauthenticated, and authenticated states',
    () {
      for (final path in [
        AppRoutes.home,
        AppRoutes.login,
        AppRoutes.splash,
        AppRoutes.showcase,
        '/missing',
      ]) {
        expect(
          authRedirect(RouteAuthStatus.unknown, path),
          path == AppRoutes.splash ? null : AppRoutes.splash,
        );
        expect(
          authRedirect(RouteAuthStatus.unauthenticated, path),
          path == AppRoutes.login ? null : AppRoutes.login,
        );
        expect(
          authRedirect(RouteAuthStatus.authenticated, path),
          path == AppRoutes.login || path == AppRoutes.splash
              ? AppRoutes.home
              : null,
        );
      }
    },
  );

  test(
    'refresh bridge notifies for stream states and cancels on disposal',
    () async {
      final controller = StreamController<int>.broadcast();
      final notifier = RouterRefreshNotifier(controller.stream);
      var calls = 0;
      notifier.addListener(() => calls++);
      controller.add(1);
      await Future<void>.delayed(Duration.zero);
      expect(calls, 1);
      notifier.dispose();
      expect(controller.hasListener, false);
      controller.add(2);
      await Future<void>.delayed(Duration.zero);
      expect(calls, 1);
      await controller.close();
    },
  );
}

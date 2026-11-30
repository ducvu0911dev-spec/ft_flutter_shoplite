import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shoplite/core/router/app_router.dart';
import 'package:shoplite/core/router/app_routes.dart';
import 'package:shoplite/core/theme/app_theme.dart';
import 'package:shoplite/core/widgets/error_view.dart';
import 'package:shoplite/core/widgets/placeholder_home_screen.dart';
import 'package:shoplite/core/widgets/widget_showcase_page.dart';
import 'package:shoplite/main.dart';

void main() {
  testWidgets('home/login go replaces the route and survives theme changes', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    dispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(const ShopLiteApp());
    await tester.pumpAndSettle();
    final router = GoRouter.of(
      tester.element(find.byType(PlaceholderHomeScreen)),
    );
    await tester.tap(find.text('Go to login'));
    await tester.pumpAndSettle();
    expect(find.text('Login is coming soon'), findsOneWidget);
    expect(find.byType(PlaceholderHomeScreen), findsNothing);
    expect(router.canPop(), false);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
    dispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(find.text('Login is coming soon'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.dark,
    );
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.byType(PlaceholderHomeScreen), findsOneWidget);
    expect(router.canPop(), false);
  });

  testWidgets(
    'showcase push preserves home and the back button returns to it',
    (tester) async {
      await tester.pumpWidget(const ShopLiteApp());
      await tester.pumpAndSettle();
      final router = GoRouter.of(
        tester.element(find.byType(PlaceholderHomeScreen)),
      );
      await tester.tap(find.text('Open widget showcase'));
      // Indeterminate progress indicators never settle.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(WidgetShowcasePage), findsOneWidget);
      expect(
        find.byType(PlaceholderHomeScreen, skipOffstage: false),
        findsOneWidget,
      );
      expect(router.canPop(), true);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(WidgetShowcasePage), findsNothing);
      expect(find.byType(PlaceholderHomeScreen), findsOneWidget);
      expect(router.canPop(), false);
    },
    skip: !kDebugMode,
  );

  testWidgets('unknown route renders ErrorView and can return home', (
    tester,
  ) async {
    final router = createAppRouter(initialLocation: '/unknown-shop-4-path');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Page not found'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.byType(PlaceholderHomeScreen), findsOneWidget);
  });

  testWidgets('login supports direct navigation', (tester) async {
    final router = createAppRouter(initialLocation: AppRoutes.login);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Login is coming soon'), findsOneWidget);
    expect(router.canPop(), false);
  });

  test('showcase route is registered only in debug mode', () {
    final router = createAppRouter();
    addTearDown(router.dispose);
    final paths = router.configuration.routes.whereType<GoRoute>().map(
      (route) => route.path,
    );
    expect(paths.contains(AppRoutes.showcase), kDebugMode);
  });
}

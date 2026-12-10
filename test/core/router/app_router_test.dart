import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/router/app_router.dart';
import 'package:shoplite/core/router/app_routes.dart';
import 'package:shoplite/core/router/auth_route_guard.dart';
import 'package:shoplite/core/widgets/error_view.dart';
import 'package:shoplite/core/widgets/loading_view.dart';
import 'package:shoplite/core/widgets/splash_page.dart';
import 'package:shoplite/core/widgets/widget_showcase_page.dart';
import 'package:shoplite/features/auth/domain/entities/auth_user.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:shoplite/features/auth/presentation/bloc/auth_event.dart';
import 'package:shoplite/features/auth/presentation/pages/login_page.dart';
import 'package:shoplite/features/products/domain/entities/product_page.dart';
import 'package:shoplite/features/products/presentation/pages/product_list_page.dart';
import 'package:shoplite/features/products/presentation/widgets/product_card.dart';
import 'package:shoplite/main.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_product_repository.dart';

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Scaffold).last));

Future<void> _showApp(
  WidgetTester tester,
  FakeAuthRepository repository, {
  String location = AppRoutes.home,
  FakeProductRepository? products,
}) async {
  await tester.pumpWidget(
    ShopLiteApp(
      authRepository: repository,
      productRepository: products ?? FakeProductRepository(),
      initialLocation: location,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await _submitLogin(tester);
  await tester.pumpAndSettle();
}

Future<void> _submitLogin(WidgetTester tester) async {
  await tester.enterText(
    find.byType(TextFormField).at(0),
    'test@example.invalid',
  );
  await tester.enterText(find.byType(TextFormField).at(1), 'test-password');
  await tester.tap(find.text('Sign in'));
}

void main() {
  testWidgets('unknown status shows splash until restoration completes', (
    tester,
  ) async {
    final pending = Completer<AuthUser?>();
    final repository = FakeAuthRepository()..onRestore = () => pending.future;
    await tester.pumpWidget(
      ShopLiteApp(
        authRepository: repository,
        productRepository: FakeProductRepository(),
      ),
    );
    await tester.pump();
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(LoginPage), findsNothing);
    expect(find.byType(ProductListPage), findsNothing);
    expect(
      _router(tester).routeInformationProvider.value.uri.path,
      AppRoutes.splash,
    );
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(repository.restoreCalls, 1);
  });

  testWidgets('successful login redirects home without a login back entry', (
    tester,
  ) async {
    final repository = FakeAuthRepository();
    final catalog = Completer<ProductPage>();
    final products = FakeProductRepository(onGetProducts: () => catalog.future);
    await _showApp(tester, repository, products: products);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(products.productCalls, 0);
    final router = _router(tester);
    await _submitLogin(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LoadingView), findsOneWidget);
    expect(products.productCalls, 1);

    catalog.complete(catalogPage([catalogProduct()]));
    await tester.pumpAndSettle();
    expect(find.byType(LoadingView), findsNothing);
    expect(find.byType(ProductCard), findsOneWidget);
    await tester.tap(find.byType(ProductCard));
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(find.byType(LoginPage, skipOffstage: false), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
    expect(router.canPop(), false);
    expect(repository.loginCalls, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsNothing);
  });

  testWidgets('logout redirects login without a protected back entry', (
    tester,
  ) async {
    final repository = FakeAuthRepository(user: authTestUser);
    await _showApp(tester, repository);
    final router = _router(tester);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(ProductListPage, skipOffstage: false), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
    expect(router.canPop(), false);
    expect(repository.user, isNull);
    expect(repository.logoutCalls, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsNothing);
  });

  testWidgets(
    'unauthenticated navigation to protected paths always reaches login',
    (tester) async {
      await _showApp(tester, FakeAuthRepository());
      final router = _router(tester);
      for (final path in [
        AppRoutes.home,
        AppRoutes.showcase,
        '/unknown-protected-path',
      ]) {
        router.go(path);
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
        expect(find.byType(LoginPage), findsOneWidget);
        expect(router.canPop(), false);
      }
    },
  );

  for (final path in [AppRoutes.login, AppRoutes.splash]) {
    testWidgets('authenticated user opening $path goes home', (tester) async {
      await _showApp(
        tester,
        FakeAuthRepository(user: authTestUser),
        location: path,
      );
      final router = _router(tester);
      expect(find.byType(ProductListPage), findsOneWidget);
      router.go(path);
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.home);
      expect(router.canPop(), false);
    });
  }

  testWidgets(
    'session restoration survives app reconstruction; logout stays logged out',
    (tester) async {
      final repository = FakeAuthRepository();
      await _showApp(tester, repository);
      await _login(tester);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await _showApp(tester, repository);
      expect(find.byType(ProductListPage), findsOneWidget);
      expect(repository.restoreCalls, 2);
      expect(repository.loginCalls, 1);
      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await _showApp(tester, repository);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(repository.restoreCalls, 3);
      expect(repository.loginCalls, 1);
    },
  );

  testWidgets('restoration failure resolves splash and shows a safe SnackBar', (
    tester,
  ) async {
    final repository = FakeAuthRepository()
      ..onRestore = () async => throw const UnknownFailure();
    await _showApp(tester, repository);
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
    expect(find.text(const UnknownFailure().message), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('logout failure keeps home and surfaces its error', (
    tester,
  ) async {
    final repository = FakeAuthRepository(user: authTestUser)
      ..onLogout = () async => throw const UnknownFailure();
    await _showApp(tester, repository);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(find.text(const UnknownFailure().message), findsOneWidget);
    expect(repository.user, same(authTestUser));
    expect(_router(tester).canPop(), false);
    repository.onLogout = null;
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text(const UnknownFailure().message), findsNothing);
    expect(_router(tester).canPop(), false);
  });

  testWidgets('showcase push preserves home and back returns to it', (
    tester,
  ) async {
    await _showApp(tester, FakeAuthRepository(user: authTestUser));
    final router = _router(tester);
    await tester.tap(find.byTooltip('Open widget showcase'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(WidgetShowcasePage), findsOneWidget);
    expect(find.byType(ProductListPage, skipOffstage: false), findsOneWidget);
    expect(router.canPop(), true);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(router.canPop(), false);
  }, skip: !kDebugMode);

  testWidgets(
    'logout also removes a pushed protected showcase from history',
    (tester) async {
      await _showApp(tester, FakeAuthRepository(user: authTestUser));
      final router = _router(tester);
      await tester.tap(find.byTooltip('Open widget showcase'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      tester
          .element(find.byType(WidgetShowcasePage))
          .read<AuthBloc>()
          .add(const LogoutRequested());
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(ProductListPage, skipOffstage: false), findsNothing);
      expect(
        find.byType(WidgetShowcasePage, skipOffstage: false),
        findsNothing,
      );
      expect(router.canPop(), false);
    },
    skip: !kDebugMode,
  );

  testWidgets('authenticated unknown route shows ErrorView and recovers home', (
    tester,
  ) async {
    await _showApp(tester, FakeAuthRepository(user: authTestUser));
    _router(tester).go('/unknown-shop-6-path');
    await tester.pumpAndSettle();
    expect(find.byType(ErrorView), findsOneWidget);
    await tester.tap(find.text('Back to home'));
    await tester.pumpAndSettle();
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('showcase route is registered only in debug mode', () {
    final notifier = ChangeNotifier();
    final router = createAppRouter(
      authStatus: () => RouteAuthStatus.authenticated,
      refreshListenable: notifier,
      homeBuilder: (context, state) => const SizedBox(),
      loginBuilder: (context, state) => const SizedBox(),
    );
    addTearDown(router.dispose);
    addTearDown(notifier.dispose);
    final paths = router.configuration.routes.whereType<GoRoute>().map(
      (route) => route.path,
    );
    expect(paths.contains(AppRoutes.showcase), kDebugMode);
    expect(paths.contains(AppRoutes.splash), true);
  });
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shoplite/core/error/app_error_handlers.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/network/dio_client.dart';
import 'package:shoplite/core/network/fault_injection_interceptor.dart';
import 'package:shoplite/core/widgets/empty_view.dart';
import 'package:shoplite/core/widgets/splash_page.dart';
import 'package:shoplite/features/auth/domain/entities/auth_user.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:shoplite/features/products/presentation/pages/product_list_page.dart';
import 'package:shoplite/features/settings/data/datasources/settings_storage.dart';
import 'package:shoplite/features/settings/domain/entities/app_theme_mode.dart';
import 'package:shoplite/features/settings/presentation/pages/settings_page.dart';
import 'package:shoplite/features/settings/presentation/widgets/settings_debug_tools.dart';
import 'package:shoplite/main.dart';

import 'support/fake_auth_repository.dart';
import 'support/fake_cart_repository.dart';
import 'support/fake_favorites_repository.dart';
import 'support/fake_order_repository.dart';
import 'support/fake_product_repository.dart';
import 'support/fake_settings_repository.dart';

void main() {
  testWidgets(
    'debug Settings controls share Dio mode and report widget errors',
    (tester) async {
      final networkClient = DioClient(tokenProvider: () => null);
      addTearDown(() => networkClient.dio.close(force: true));
      final faults = networkClient.faultInjection!;
      await tester.pumpWidget(
        ShopLiteApp(
          authRepository: FakeAuthRepository(user: authTestUser),
          productRepository: FakeProductRepository(),
          cartRepository: FakeCartRepository(),
          orderRepository: FakeOrderRepository(),
          favoritesRepository: FakeFavoritesRepository(),
          settingsRepository: FakeSettingsRepository(),
          initialThemeMode: AppThemeMode.system,
          settingsDebugTools: SettingsDebugTools(faultInjection: faults),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(NavigationDestination, 'Setting'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('none'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('http500').last);
      await tester.pumpAndSettle();
      expect(faults.mode, FaultInjectionMode.http500);

      final logs = <String>[];
      final debugPrintBefore = debugPrint;
      final flutterHookBefore = FlutterError.onError;
      final dispatcher = PlatformDispatcher.instance;
      final platformHookBefore = dispatcher.onError;
      final errorWidgetBefore = ErrorWidget.builder;
      try {
        debugPrint = (message, {wrapWidth}) => logs.add(message!);
        installAppErrorHandlers();
        await tester.tap(find.text('Throw sync error'));
        await tester.pumpAndSettle();
        expect(find.text(const UnknownFailure().message), findsOneWidget);
        expect(find.text('Debug sync build error'), findsNothing);
        expect(logs.single, contains('_SyncErrorProbeState.build'));

        logs.clear();
        final stack = StackTrace.current;
        expect(
          dispatcher.onError!(StateError('private detail'), stack),
          isTrue,
        );
        expect(logs.single, contains(stack.toString()));
        expect(logs.single, isNot(contains('private detail')));
      } finally {
        debugPrint = debugPrintBefore;
        FlutterError.onError = flutterHookBefore;
        dispatcher.onError = platformHookBefore;
        ErrorWidget.builder = errorWidgetBefore;
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('product list follows the device light and dark theme', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    dispatcher.platformBrightnessTestValue = Brightness.light;

    final repository = FakeAuthRepository(user: authTestUser);
    final products = FakeProductRepository();
    final savedProduct = catalogProduct();
    final favorites = FakeFavoritesRepository(products: [savedProduct]);
    await tester.pumpWidget(
      ShopLiteApp(
        authRepository: repository,
        productRepository: products,
        cartRepository: FakeCartRepository(),
        orderRepository: FakeOrderRepository(),
        favoritesRepository: favorites,
        settingsRepository: FakeSettingsRepository(),
        initialThemeMode: AppThemeMode.system,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ShopLite'), findsOneWidget);
    expect(find.byType(ProductListPage), findsOneWidget);
    expect(find.byType(EmptyView), findsOneWidget);

    ThemeData currentTheme() =>
        Theme.of(tester.element(find.byType(ProductListPage)));

    expect(currentTheme().useMaterial3, isTrue);
    expect(currentTheme().brightness, Brightness.light);

    dispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();

    expect(currentTheme().useMaterial3, isTrue);
    expect(currentTheme().brightness, Brightness.dark);

    dispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();

    expect(currentTheme().brightness, Brightness.light);
    expect(repository.restoreCalls, 1);
    expect(products.productCalls, 1);
    expect(favorites.loadCalls, 1);
    final favoritesBloc = tester
        .element(find.byType(ProductListPage))
        .read<FavoritesBloc>();
    expect(favoritesBloc.state.items, [savedProduct]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saved theme is applied on the first frame and changes persist', (
    tester,
  ) async {
    final dispatcher = tester.binding.platformDispatcher;
    addTearDown(dispatcher.clearPlatformBrightnessTestValue);
    dispatcher.platformBrightnessTestValue = Brightness.light;
    SharedPreferences.setMockInitialValues({
      SettingsStorage.themeModeKey: 'dark',
    });
    final preferences = await SharedPreferences.getInstance();
    final auth = FakeAuthRepository(user: authTestUser);
    final products = FakeProductRepository();

    Future<void> mountApp() async {
      final settings = SettingsStorage(preferences);
      await tester.pumpWidget(
        ShopLiteApp(
          authRepository: auth,
          productRepository: products,
          cartRepository: FakeCartRepository(),
          orderRepository: FakeOrderRepository(),
          favoritesRepository: FakeFavoritesRepository(),
          settingsRepository: settings,
          initialThemeMode: settings.loadThemeMode(),
        ),
      );
    }

    Brightness brightnessOf(Type page) =>
        Theme.of(tester.element(find.byType(page))).brightness;

    final initialAuth = Completer<AuthUser?>();
    auth.onRestore = () => initialAuth.future;
    await mountApp();
    expect(brightnessOf(SplashPage), Brightness.dark);
    initialAuth.complete(authTestUser);
    await tester.pumpAndSettle();
    expect(brightnessOf(ProductListPage), Brightness.dark);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Setting'));
    await tester.pumpAndSettle();
    expect(brightnessOf(SettingsPage), Brightness.dark);
    expect(
      tester
          .widget<SegmentedButton<AppThemeMode>>(
            find.byType(SegmentedButton<AppThemeMode>),
          )
          .selected,
      {AppThemeMode.dark},
    );
    await tester.tap(find.text('Light'));
    await tester.pump();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    await tester.pumpAndSettle();
    expect(brightnessOf(SettingsPage), Brightness.light);
    expect(products.productCalls, 1);
    await preferences.reload();
    expect(SettingsStorage(preferences).loadThemeMode(), AppThemeMode.light);

    await tester.pumpWidget(const SizedBox.shrink());
    dispatcher.platformBrightnessTestValue = Brightness.dark;
    final restoredAuth = Completer<AuthUser?>();
    auth.onRestore = () => restoredAuth.future;
    await mountApp();
    expect(brightnessOf(SplashPage), Brightness.light);
    restoredAuth.complete(authTestUser);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(NavigationDestination, 'Setting'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('System'));
    await tester.pumpAndSettle();
    expect(brightnessOf(SettingsPage), Brightness.dark);
    await preferences.reload();
    expect(SettingsStorage(preferences).loadThemeMode(), AppThemeMode.system);
  });
}

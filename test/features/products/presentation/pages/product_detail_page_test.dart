import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/core/widgets/app_button.dart';
import 'package:shoplite/core/widgets/loading_view.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_bloc.dart';
import 'package:shoplite/features/cart/presentation/bloc/cart_event.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_event.dart';
import 'package:shoplite/features/products/domain/entities/product.dart';
import 'package:shoplite/features/products/presentation/pages/product_detail_page.dart';
import 'package:shoplite/features/products/presentation/widgets/image_carousel.dart';
import 'package:shoplite/features/products/presentation/widgets/product_thumbnail.dart';

import '../../../../support/fake_cart_repository.dart';
import '../../../../support/fake_favorites_repository.dart';
import '../../../../support/fake_product_repository.dart';

Product _product(int stock) => Product(
  id: 1,
  title: 'Adjustable desk lamp',
  brand: 'Bright Home',
  description: List.filled(35, 'A lamp with an adjustable shade.').join(' '),
  category: 'home-decoration',
  price: 250000,
  rating: 4.5,
  stock: stock,
  thumbnail: 'https://example.invalid/lamp.jpg',
  imageUrls: const [
    'https://example.invalid/front.jpg',
    'https://example.invalid/side.jpg',
  ],
);

Future<void> _show(WidgetTester tester, FakeProductRepository repository) =>
    tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) =>
                CartBloc(repository: FakeCartRepository())
                  ..add(const CartStarted()),
          ),
          BlocProvider(
            create: (_) =>
                FavoritesBloc(repository: FakeFavoritesRepository())
                  ..add(const FavoritesStarted()),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: ProductDetailPage(id: 1, repository: repository),
        ),
      ),
    );

void main() {
  testWidgets('loading and offline error transition to success on retry', (
    tester,
  ) async {
    final first = Completer<Product>();
    final repository = FakeProductRepository(
      onGetProductById: (_) =>
          first.isCompleted ? Future.value(_product(10)) : first.future,
    );
    await _show(tester, repository);
    expect(find.byType(LoadingView), findsOneWidget);
    first.completeError(const NetworkFailure());
    await tester.pumpAndSettle();
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Adjustable desk lamp'), findsOneWidget);
    expect(find.text('250.000 ₫'), findsOneWidget);
    expect(repository.detailRequests, [1, 1]);
  });

  for (final failure in [const TimeoutFailure(), const ServerFailure(503)]) {
    testWidgets('detail Retry recovers from ${failure.runtimeType}', (
      tester,
    ) async {
      var calls = 0;
      final repository = FakeProductRepository(
        onGetProductById: (_) async {
          if (++calls == 1) throw failure;
          return _product(10);
        },
      );
      await _show(tester, repository);
      await tester.pumpAndSettle();
      expect(find.text(failure.message), findsOneWidget);
      expect(find.byType(LoadingView), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Adjustable desk lamp'), findsOneWidget);
      expect(repository.detailRequests, [1, 1]);
    });
  }

  for (final (error, failure) in [
    (const ParseFailure(), const ParseFailure()),
    (StateError('private detail'), const UnknownFailure()),
  ]) {
    testWidgets('detail ${failure.runtimeType} ends loading without Retry', (
      tester,
    ) async {
      await _show(
        tester,
        FakeProductRepository(onGetProductById: (_) async => throw error),
      );
      await tester.pumpAndSettle();
      expect(find.text(failure.message), findsOneWidget);
      expect(find.byType(LoadingView), findsNothing);
      expect(find.text('Try again'), findsNothing);
      expect(find.text('private detail'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  for (final stock in [0, 10, 11]) {
    testWidgets('stock $stock controls the badge and cart button', (
      tester,
    ) async {
      await _show(
        tester,
        FakeProductRepository(onGetProductById: (_) async => _product(stock)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Out of stock'),
        stock == 0 ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Low stock'),
        stock == 10 ? findsOneWidget : findsNothing,
      );
      final button = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Add to cart'),
      );
      expect(button.onPressed, stock == 0 ? isNull : isNotNull);
    });
  }

  testWidgets(
    'swipe updates the indicator, preserves the carousel, and shows broken image fallback',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await _show(
        tester,
        FakeProductRepository(onGetProductById: (_) async => _product(10)),
      );
      await tester.pumpAndSettle();
      final pageView = tester.widget<PageView>(find.byType(PageView));
      expect(find.bySemanticsLabel('Image 1 of 2'), findsOneWidget);
      expect(find.byIcon(Icons.broken_image_outlined), findsWidgets);
      await tester.drag(find.byType(PageView), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Image 2 of 2'), findsOneWidget);
      expect(tester.widget<PageView>(find.byType(PageView)), same(pageView));
      expect(
        find
            .byWidgetPredicate(
              (widget) =>
                  widget is ProductThumbnail && widget.url.endsWith('side.jpg'),
            )
            .hitTestable(),
        findsOneWidget,
      );
      semantics.dispose();
      await tester.pumpWidget(const SizedBox());
      expect(() => pageView.controller!.addListener(() {}), throwsFlutterError);
    },
  );

  for (final size in [const Size(390, 800), const Size(800, 390)]) {
    testWidgets('long description scrolls at 1.3x in $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final product = _product(10);
      await _show(
        tester,
        FakeProductRepository(onGetProductById: (_) async => product),
      );
      await tester.pumpAndSettle();
      final title = tester.getTopLeft(find.text(product.title));
      final image = tester.getTopLeft(find.byType(ImageCarousel));
      if (size.width >= 600) {
        expect(title.dx, greaterThan(image.dx));
        expect(title.dy, closeTo(image.dy, 10));
      } else {
        expect(title.dy, greaterThan(image.dy));
      }
      final scroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(SingleChildScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scroll.position.maxScrollExtent, greaterThan(0));
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}

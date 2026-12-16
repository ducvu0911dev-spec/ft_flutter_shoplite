import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_bloc.dart';
import 'package:shoplite/features/favorites/presentation/bloc/favorites_event.dart';
import 'package:shoplite/features/products/presentation/widgets/product_card.dart';
import 'package:shoplite/features/products/presentation/widgets/product_grid_item.dart';
import 'package:shoplite/features/products/presentation/widgets/product_price_rating.dart';
import 'package:shoplite/features/products/presentation/widgets/product_thumbnail.dart';

import '../../../../support/fake_product_repository.dart';
import '../../../../support/fake_favorites_repository.dart';

Widget _withFavorites(Widget child) => BlocProvider(
  create: (_) =>
      FavoritesBloc(repository: FakeFavoritesRepository())
        ..add(const FavoritesStarted()),
  child: child,
);

void main() {
  testWidgets('both cards truncate long titles at 1.3× text scale', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 720);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    const title =
        'An extra long football product title with enough words to spill '
        'onto more than two lines at this width and text scale, with even more words '
        'for a list card with a wider text area';
    final product = catalogProduct(title: title);
    var taps = 0;
    await tester.pumpWidget(
      _withFavorites(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  ProductCard(product: product, onTap: () => taps++),
                  SizedBox(
                    width: 158,
                    height: ProductGridItem.extentFor(context),
                    child: ProductGridItem(product: product),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final titles = find.text(title);
    expect(titles, findsNWidgets(2));
    for (final titleWidget in tester.widgetList<Text>(titles)) {
      expect(titleWidget.maxLines, 2);
      expect(titleWidget.overflow, TextOverflow.ellipsis);
    }
    for (final paragraph in tester.renderObjectList<RenderParagraph>(titles)) {
      expect(paragraph.didExceedMaxLines, isTrue);
    }
    expect(find.byType(ProductThumbnail), findsNWidgets(2));
    expect(find.byType(ProductPriceRating), findsNWidgets(2));
    expect(find.text('sports'), findsNWidgets(2));
    expect(find.text('250.000 ₫'), findsNWidgets(2));
    expect(find.text('4.5'), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    await tester.tap(titles.first);
    expect(taps, 1);
  });

  testWidgets('thumbnail shows a placeholder for a broken URL', (tester) async {
    final product = catalogProduct(id: 2);
    await tester.pumpWidget(
      _withFavorites(
        MaterialApp(
          home: Scaffold(body: ProductCard(product: product)),
        ),
      ),
    );

    final thumbnail = tester.widget<Image>(find.byType(Image));
    expect(thumbnail.image, isA<NetworkImage>());
    expect((thumbnail.image as NetworkImage).url, product.thumbnail);
    expect(find.byIcon(Icons.image_outlined), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

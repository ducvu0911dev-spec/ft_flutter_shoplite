import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/features/products/presentation/widgets/product_card.dart';

import '../../../../support/fake_product_repository.dart';

void main() {
  testWidgets('card fits a two-column grid tile at 1.3× text scale', (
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
        'onto more than two lines at this width and text scale';
    final product = catalogProduct(title: title);
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 158,
              height: 299,
              child: ProductCard(product: product, onTap: () => taps++),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final titleFinder = find.text(title);
    final titleWidget = tester.widget<Text>(titleFinder);
    expect(titleWidget.maxLines, 2);
    expect(titleWidget.overflow, TextOverflow.ellipsis);
    expect(
      tester.renderObject<RenderParagraph>(titleFinder).didExceedMaxLines,
      isTrue,
    );
    expect(find.text('sports'), findsOneWidget);
    expect(find.text(r'$250000.00'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(titleFinder);
    expect(taps, 1);
  });

  testWidgets('thumbnail shows a placeholder for a broken URL', (tester) async {
    final product = catalogProduct(id: 2);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ProductCard(product: product)),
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

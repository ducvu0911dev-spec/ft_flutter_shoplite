import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/entities/product.dart';
import 'product_price_rating.dart';
import 'product_thumbnail.dart';

class ProductGridItem extends StatelessWidget {
  const ProductGridItem({super.key, required this.product, this.onTap});

  final Product product;
  final VoidCallback? onTap;

  static const _titleLines = 2;
  static const _titleSpacing = 2.0;
  static const _categorySpacing = 4.0;
  static const _detailsPadding = EdgeInsets.fromLTRB(12, 8, 12, 8);

  static double extentFor(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final textScaler = MediaQuery.textScalerOf(context);
    final thumbnailHeight = MediaQuery.sizeOf(context).height < 450
        ? 76.0
        : 128.0;

    // Android can scale each font size differently.
    double lineHeight(TextStyle style) =>
        (textScaler.scale(style.fontSize!) * (style.height ?? 1.5))
            .ceilToDouble();

    final labelHeight = lineHeight(textTheme.bodySmall!);
    return thumbnailHeight +
        _detailsPadding.vertical +
        _titleLines * lineHeight(textTheme.titleMedium!) +
        _titleSpacing +
        labelHeight +
        _categorySpacing +
        lineHeight(textTheme.titleSmall!) +
        ProductPriceRating.spacing +
        math.max(ProductPriceRating.ratingIconSize, labelHeight);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          InkWell(
            onTap: onTap,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ProductThumbnail(
                    url: product.thumbnail,
                    fit: BoxFit.contain,
                  ),
                ),
                Padding(
                  padding: _detailsPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.title,
                        style: theme.textTheme.titleMedium,
                        maxLines: _titleLines,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: _titleSpacing),
                      Text(
                        product.category,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: _categorySpacing),
                      ProductPriceRating(
                        price: product.price,
                        rating: product.rating,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          PositionedDirectional(
            top: 4,
            end: 4,
            child: Material(
              color: theme.colorScheme.surface,
              shape: const CircleBorder(),
              child: FavoriteButton(product: product),
            ),
          ),
        ],
      ),
    );
  }
}

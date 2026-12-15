import 'package:flutter/material.dart';

import '../../../../core/formatting/vnd_price.dart';

class ProductPriceRating extends StatelessWidget {
  const ProductPriceRating({
    super.key,
    required this.price,
    required this.rating,
  });

  final double price;
  final double rating;

  static const ratingIconSize = 18.0;
  static const spacing = 2.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formatVnd(price),
          style: theme.textTheme.titleSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: spacing),
        Row(
          children: [
            Icon(
              Icons.star_rounded,
              size: ratingIconSize,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                rating.toStringAsFixed(1),
                style: theme.textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

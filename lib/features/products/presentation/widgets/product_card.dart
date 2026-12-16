import 'package:flutter/material.dart';

import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/entities/product.dart';
import 'product_price_rating.dart';
import 'product_thumbnail.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, this.onTap});

  final Product product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 96,
                    child: ProductThumbnail(url: product.thumbnail),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            product.title,
                            style: theme.textTheme.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            product.category,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          ProductPriceRating(
                            price: product.price,
                            rating: product.rating,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          FavoriteButton(product: product),
        ],
      ),
    );
  }
}

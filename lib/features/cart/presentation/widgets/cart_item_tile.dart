import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/formatting/vnd_price.dart';
import '../../../products/presentation/widgets/product_thumbnail.dart';
import '../../domain/entities/cart_item.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_event.dart';

class CartItemTile extends StatelessWidget {
  const CartItemTile({super.key, required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final cart = context.read<CartBloc>();
    final lineTotal = formatVndHundredths(item.lineTotalInHundredths);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox.square(
                    dimension: 64,
                    child: ProductThumbnail(url: item.thumbnail),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title, style: textTheme.titleMedium),
                      Text(
                        '${formatVndHundredths(item.unitPriceInHundredths)} each',
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Remove item',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => cart.add(CartItemRemoved(item.productId)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              overflowSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Decrease quantity',
                      icon: const Icon(Icons.remove),
                      onPressed: () =>
                          cart.add(CartQuantityDecremented(item.productId)),
                    ),
                    Text(
                      '${item.quantity}',
                      semanticsLabel: 'Quantity ${item.quantity}',
                    ),
                    IconButton(
                      tooltip: 'Increase quantity',
                      icon: const Icon(Icons.add),
                      onPressed: item.quantity < item.stockLimit
                          ? () => cart.add(
                              CartItemAdded.forProductId(item.productId),
                            )
                          : null,
                    ),
                  ],
                ),
                Text(
                  lineTotal,
                  style: textTheme.titleMedium,
                  semanticsLabel: 'Line total $lineTotal',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

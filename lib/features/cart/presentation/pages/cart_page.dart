import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatting/vnd_price.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/entities/cart_item.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_event.dart';
import '../bloc/cart_state.dart';
import '../widgets/cart_item_tile.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cart')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: BlocBuilder<CartBloc, CartState>(
              buildWhen: (previous, current) =>
                  previous.status != current.status ||
                  previous.failure != current.failure ||
                  !listEquals(
                    previous.items.map((item) => item.productId).toList(),
                    current.items.map((item) => item.productId).toList(),
                  ),
              builder: (context, state) {
                if (state.status == CartStatus.loading) {
                  return const LoadingView(message: 'Loading cart…');
                }
                if (state.status == CartStatus.failure) {
                  return ErrorView.fromFailure(
                    state.failure!,
                    onRetry: () =>
                        context.read<CartBloc>().add(const CartStarted()),
                  );
                }
                if (state.items.isEmpty) {
                  return EmptyView(
                    icon: Icons.shopping_cart_outlined,
                    message: 'Your cart is empty.',
                    action: AppButton(
                      label: 'Browse products',
                      onPressed: () => context.go(AppRoutes.home),
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: state.items.length,
                        itemBuilder: (context, index) {
                          final item = state.items[index];
                          return _CartRow(
                            key: ValueKey('cart-row-${item.productId}'),
                            productId: item.productId,
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    const _CartSummary(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  const _CartRow({super.key, required this.productId});

  final int productId;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<CartBloc, CartState, CartItem?>(
      selector: (state) => state.itemForProduct(productId),
      builder: (context, item) => item == null
          ? const SizedBox.shrink()
          : CartItemTile(key: ValueKey(productId), item: item),
    );
  }
}

class _CartSummary extends StatelessWidget {
  const _CartSummary();

  @override
  Widget build(BuildContext context) {
    final (totalQuantity, totalInHundredths) = context.select(
      (CartBloc bloc) =>
          (bloc.state.totalQuantity, bloc.state.grandTotalInHundredths),
    );
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OverflowBar(
            alignment: MainAxisAlignment.spaceBetween,
            spacing: 8,
            overflowSpacing: 4,
            children: [
              Text(totalQuantity == 1 ? '1 item' : '$totalQuantity items'),
              Text(
                'Total ${formatVndHundredths(totalInHundredths)}',
                style: textTheme.titleMedium,
              ),
            ],
          ),
          const SizedBox(height: 8),
          AppButton(
            label: 'Checkout',
            onPressed: () => context.push(AppRoutes.checkout),
          ),
        ],
      ),
    );
  }
}

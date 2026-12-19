import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatting/vnd_price.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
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
                          return CartItemTile(
                            key: ValueKey(item.productId),
                            item: item,
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    _CartSummary(
                      totalQuantity: state.totalQuantity,
                      totalInHundredths: state.grandTotalInHundredths,
                    ),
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

class _CartSummary extends StatelessWidget {
  const _CartSummary({
    required this.totalQuantity,
    required this.totalInHundredths,
  });

  final int totalQuantity;
  final int totalInHundredths;

  @override
  Widget build(BuildContext context) {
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

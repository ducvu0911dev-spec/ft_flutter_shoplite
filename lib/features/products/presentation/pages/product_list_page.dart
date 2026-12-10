import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/usecases/get_catalog_start.dart';
import '../bloc/product_bloc.dart';
import '../bloc/product_event.dart';
import '../bloc/product_state.dart';
import '../widgets/product_card.dart';

class ProductListPage extends StatelessWidget {
  const ProductListPage({
    super.key,
    required this.getCatalogStart,
    required this.onLogout,
    this.onOpenShowcase,
  });

  final GetCatalogStart getCatalogStart;
  final VoidCallback onLogout;
  final VoidCallback? onOpenShowcase;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          ProductBloc(getCatalogStart: getCatalogStart)
            ..add(const ProductsStarted()),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ShopLite'),
          actions: [
            if (onOpenShowcase != null)
              IconButton(
                tooltip: 'Open widget showcase',
                icon: const Icon(Icons.widgets_outlined),
                onPressed: onOpenShowcase,
              ),
            TextButton(onPressed: onLogout, child: const Text('Log out')),
          ],
        ),
        body: SafeArea(
          top: false,
          child: BlocBuilder<ProductBloc, ProductState>(
            buildWhen: (previous, current) => previous.status != current.status,
            builder: (context, state) => switch (state.status) {
              ProductStatus.initial || ProductStatus.loading =>
                const LoadingView(message: 'Loading products…'),
              ProductStatus.failure => ErrorView.fromFailure(
                state.failure!,
                onRetry: () =>
                    context.read<ProductBloc>().add(const ProductsStarted()),
              ),
              ProductStatus.empty => const EmptyView(
                icon: Icons.shopping_bag_outlined,
                message: 'No products available.',
              ),
              ProductStatus.success => ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: state.products.length,
                itemBuilder: (context, index) {
                  final product = state.products[index];
                  return ProductCard(
                    key: ValueKey(product.id),
                    product: product,
                  );
                },
              ),
            },
          ),
        ),
      ),
    );
  }
}

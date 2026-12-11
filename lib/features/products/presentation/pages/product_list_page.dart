import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/entities/product.dart';
import '../../domain/usecases/get_catalog_start.dart';
import '../bloc/product_bloc.dart';
import '../bloc/product_event.dart';
import '../bloc/product_state.dart';
import '../bloc/view_mode_cubit.dart';
import '../widgets/product_card.dart';
import '../widgets/product_grid_item.dart';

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
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              ProductBloc(getCatalogStart: getCatalogStart)
                ..add(const ProductsStarted()),
        ),
        BlocProvider(create: (_) => ViewModeCubit()),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ShopLite'),
          actions: [
            const _ViewModeToggle(),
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
              ProductStatus.success => _ProductResults(
                products: state.products,
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _ViewModeToggle extends StatelessWidget {
  const _ViewModeToggle();

  @override
  Widget build(BuildContext context) {
    final enabled = context.select(
      (ProductBloc bloc) => bloc.state.status == ProductStatus.success,
    );
    final mode = context.watch<ViewModeCubit>().state;

    return IconButton(
      tooltip: mode == ViewMode.list
          ? 'Switch to grid view'
          : 'Switch to list view',
      icon: mode == ViewMode.list
          ? const Icon(Icons.grid_view)
          : const Icon(Icons.view_list),
      onPressed: enabled ? context.read<ViewModeCubit>().toggle : null,
    );
  }
}

class _ProductResults extends StatelessWidget {
  const _ProductResults({required this.products});

  final List<Product> products;

  static const _spacing = 12.0;

  @override
  Widget build(BuildContext context) {
    return switch (context.watch<ViewModeCubit>().state) {
      ViewMode.list => ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          return ProductCard(key: ValueKey(product.id), product: product);
        },
      ),
      ViewMode.grid => GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 198,
          crossAxisSpacing: _spacing,
          mainAxisSpacing: _spacing,
          mainAxisExtent: ProductGridItem.extentFor(context),
        ),
        itemCount: products.length,
        itemBuilder: (context, index) {
          final product = products[index];
          return ProductGridItem(key: ValueKey(product.id), product: product);
        },
      ),
    };
  }
}

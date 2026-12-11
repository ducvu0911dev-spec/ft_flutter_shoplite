import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../bloc/product_bloc.dart';
import '../bloc/product_event.dart';
import '../bloc/product_state.dart';
import '../bloc/view_mode_cubit.dart';
import '../widgets/product_card.dart';
import '../widgets/product_category_chips.dart';
import '../widgets/product_grid_item.dart';
import '../widgets/product_search_field.dart';

class ProductListPage extends StatelessWidget {
  const ProductListPage({
    super.key,
    required this.repository,
    required this.onLogout,
    this.onOpenShowcase,
  });

  final ProductRepository repository;
  final VoidCallback onLogout;
  final VoidCallback? onOpenShowcase;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) =>
              ProductBloc(repository: repository)..add(const ProductsStarted()),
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
        body: const SafeArea(top: false, child: _CatalogBody()),
      ),
    );
  }
}

class _CatalogBody extends StatefulWidget {
  const _CatalogBody();

  @override
  State<_CatalogBody> createState() => _CatalogBodyState();
}

class _CatalogBodyState extends State<_CatalogBody> {
  final _searchFieldKey = GlobalKey<ProductSearchFieldState>();

  void _clearFilters() {
    _searchFieldKey.currentState?.clear();
    FocusScope.of(context).unfocus();
    context.read<ProductBloc>().add(const ProductFiltersCleared());
  }

  @override
  Widget build(BuildContext context) {
    final hasLoaded = context.select(
      (ProductBloc bloc) => bloc.state.hasLoadedCatalog,
    );
    if (!hasLoaded) return const _CatalogContent();

    return LayoutBuilder(
      builder: (context, constraints) => Column(
        children: [
          // Keep the controls scrollable when the keyboard reduces the viewport.
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .8),
            child: SingleChildScrollView(
              primary: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: ProductSearchField(
                      key: _searchFieldKey,
                      onChanged: (query) => context.read<ProductBloc>().add(
                        SearchQueryChanged(query),
                      ),
                    ),
                  ),
                  const ProductCategoryChips(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 2, child: _FilterProgress()),
          Expanded(child: _CatalogContent(onClearFilters: _clearFilters)),
        ],
      ),
    );
  }
}

class _FilterProgress extends StatelessWidget {
  const _FilterProgress();

  @override
  Widget build(BuildContext context) {
    final filtering = context.select(
      (ProductBloc bloc) => bloc.state.status == ProductStatus.filtering,
    );
    return filtering
        ? const LinearProgressIndicator(semanticsLabel: 'Filtering products')
        : const SizedBox.shrink();
  }
}

class _CatalogContent extends StatelessWidget {
  const _CatalogContent({this.onClearFilters});

  final VoidCallback? onClearFilters;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProductBloc, ProductState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.products != current.products,
      builder: (context, state) => switch (state.status) {
        ProductStatus.initial || ProductStatus.loading => const LoadingView(
          message: 'Loading products…',
        ),
        ProductStatus.failure => _CatalogMessage(
          child: ErrorView.fromFailure(
            state.failure!,
            onRetry: () =>
                context.read<ProductBloc>().add(const ProductsRetried()),
          ),
        ),
        ProductStatus.empty => _CatalogMessage(
          child: EmptyView(
            icon: Icons.shopping_bag_outlined,
            message: switch (state) {
              ProductState(:final query) when query.isNotEmpty =>
                'No products match “$query”.',
              ProductState(selectedCategory: String()) =>
                'No products in this category.',
              _ => 'No products available.',
            },
            action: state.query.isNotEmpty || state.selectedCategory != null
                ? AppButton(label: 'Clear filters', onPressed: onClearFilters)
                : null,
          ),
        ),
        ProductStatus.success ||
        ProductStatus.filtering => _ProductResults(products: state.products),
      },
    );
  }
}

class _CatalogMessage extends StatelessWidget {
  const _CatalogMessage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        primary: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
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

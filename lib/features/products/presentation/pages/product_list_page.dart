import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../../core/widgets/offline_banner.dart';
import '../../../cart/presentation/widgets/cart_badge_button.dart';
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
    this.onOpenShowcase,
    this.onOpenProductLink,
  });

  final ProductRepository repository;
  final VoidCallback? onOpenShowcase;
  final VoidCallback? onOpenProductLink;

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
            IconButton(
              tooltip: 'Open favorites',
              icon: const Icon(Icons.favorite_border),
              onPressed: () => context.push(AppRoutes.favorites),
            ),
            const CartBadgeButton(),
            IconButton(
              tooltip: 'Open settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.push(AppRoutes.settings),
            ),
            if (onOpenShowcase != null || onOpenProductLink != null)
              PopupMenuButton<VoidCallback>(
                tooltip: 'Developer tools',
                onSelected: (open) => open(),
                itemBuilder: (context) => [
                  if (onOpenShowcase != null)
                    PopupMenuItem(
                      value: onOpenShowcase,
                      child: const Text('Open widget showcase'),
                    ),
                  if (onOpenProductLink != null)
                    PopupMenuItem(
                      value: onOpenProductLink,
                      child: const Text('Open demo product link'),
                    ),
                ],
              ),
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
    return BlocListener<ProductBloc, ProductState>(
      listenWhen: (previous, current) =>
          previous.isRefreshing && current.refreshFailure != null,
      listener: (context, state) {
        final failure = state.refreshFailure!;
        final bloc = context.read<ProductBloc>();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(failure.message),
              action: failure.isRecoverable && !state.isStale
                  ? SnackBarAction(
                      label: 'Retry',
                      onPressed: () {
                        if (!bloc.isClosed &&
                            bloc.state.refreshFailure == failure) {
                          bloc.add(const ProductsRefreshed());
                        }
                      },
                    )
                  : null,
            ),
          );
      },
      child: BlocBuilder<ProductBloc, ProductState>(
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
          ProductStatus.success ||
          ProductStatus.empty ||
          ProductStatus.filtering => _ProductResults(
            state: state,
            onClearFilters: onClearFilters,
          ),
        },
      ),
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

class _ProductResults extends StatefulWidget {
  const _ProductResults({required this.state, this.onClearFilters});

  final ProductState state;
  final VoidCallback? onClearFilters;

  @override
  State<_ProductResults> createState() => _ProductResultsState();
}

class _ProductResultsState extends State<_ProductResults> {
  static const _loadMoreThreshold = 300.0;
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController(keepScrollOffset: false)
      ..addListener(_checkNextPage);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _checkNextPage() {
    if (!mounted || !_scrollController.hasClients) return;

    final position = _scrollController.position;
    final bloc = context.read<ProductBloc>();
    final state = bloc.state;
    if (position.hasContentDimensions &&
        position.extentAfter < _loadMoreThreshold &&
        state.canLoadMore &&
        state.loadMoreStatus == LoadMoreStatus.idle) {
      bloc.add(const ProductsNextPageRequested());
    }
  }

  Future<void> _refresh() {
    final completion = Completer<void>();
    context.read<ProductBloc>().add(ProductsRefreshed(completion: completion));
    return completion.future;
  }

  @override
  Widget build(BuildContext context) {
    final mode = context.watch<ViewModeCubit>().state;
    final state = widget.state;
    final showEmpty = state.status == ProductStatus.empty && !state.hasMore;

    // Recheck after a page finishes even when its items did not change the extent.
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkNextPage());

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) {
        if (notification.depth == 0) _checkNextPage();
        return false;
      },
      child: RefreshIndicator(
        notificationPredicate: (notification) =>
            state.canRefresh && notification.depth == 0,
        onRefresh: _refresh,
        child: CustomScrollView(
          key: ValueKey(mode),
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (state.isStale)
              PinnedHeaderSliver(
                child: OfflineBanner(
                  showRetry: state.refreshFailure?.isRecoverable != false,
                  onRetry: state.canRefresh && !state.isRefreshing
                      ? () => context.read<ProductBloc>().add(
                          const ProductsRefreshed(),
                        )
                      : null,
                ),
              ),
            if (showEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _CatalogEmptyView(
                  state: state,
                  onClearFilters: widget.onClearFilters,
                ),
              )
            else ...[
              if (state.products.isNotEmpty) const _ProductSliver(),
              if (state.canRefresh)
                SliverToBoxAdapter(
                  child: _PaginationFooter(
                    state: state,
                    onRetry: () => context.read<ProductBloc>().add(
                      const ProductsNextPageRequested(),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CatalogEmptyView extends StatelessWidget {
  const _CatalogEmptyView({required this.state, this.onClearFilters});

  final ProductState state;
  final VoidCallback? onClearFilters;

  @override
  Widget build(BuildContext context) {
    return EmptyView(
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
    );
  }
}

class _ProductSliver extends StatelessWidget {
  const _ProductSliver();

  static const _spacing = 12.0;

  @override
  Widget build(BuildContext context) {
    final products = context.select<ProductBloc, List<Product>>(
      (bloc) => bloc.state.products,
    );
    final mode = context.watch<ViewModeCubit>().state;
    return SliverPadding(
      padding: mode == ViewMode.list
          ? const EdgeInsets.fromLTRB(16, 16, 16, 4)
          : const EdgeInsets.all(16),
      sliver: switch (mode) {
        ViewMode.list => SliverList.builder(
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return ProductCard(
              key: ValueKey(product.id),
              product: product,
              onTap: () => context.push(AppRoutes.productPath(product.id)),
            );
          },
        ),
        ViewMode.grid => SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 198,
            crossAxisSpacing: _spacing,
            mainAxisSpacing: _spacing,
            mainAxisExtent: ProductGridItem.extentFor(context),
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return ProductGridItem(
              key: ValueKey(product.id),
              product: product,
              onTap: () => context.push(AppRoutes.productPath(product.id)),
            );
          },
        ),
      },
    );
  }
}

class _PaginationFooter extends StatelessWidget {
  const _PaginationFooter({required this.state, required this.onRetry});

  final ProductState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return switch (state.loadMoreStatus) {
      LoadMoreStatus.loading => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: 'Loading more products',
            ),
          ),
        ),
      ),
      LoadMoreStatus.failure => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(state.loadMoreFailure!.message)),
            if (state.loadMoreFailure!.isRecoverable)
              TextButton(
                onPressed: state.canLoadMore ? onRetry : null,
                child: const Text('Retry'),
              ),
          ],
        ),
      ),
      LoadMoreStatus.idle when !state.hasMore => Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          "You've reached the end",
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      LoadMoreStatus.idle => const SizedBox.shrink(),
    };
  }
}

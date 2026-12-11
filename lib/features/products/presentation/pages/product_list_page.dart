import 'dart:math' as math;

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
              ProductStatus.success => LayoutBuilder(
                builder: (context, constraints) {
                  const padding = 16.0;
                  const spacing = 12.0;
                  final textScaler = MediaQuery.textScalerOf(context);
                  final textTheme = Theme.of(context).textTheme;
                  final titleStyle = textTheme.titleMedium!;
                  final titleSize = textScaler.scale(titleStyle.fontSize!);
                  final minimumCardWidth = math.max(150.0, titleSize * 7);
                  final gridWidth = constraints.maxWidth - 2 * padding;
                  final columns =
                      ((gridWidth + spacing) / (minimumCardWidth + spacing))
                          .floor();

                  // Android scales each font size differently.
                  double lineHeight(TextStyle style) =>
                      textScaler.scale(style.fontSize!) * (style.height ?? 1.5);
                  final labelHeight = lineHeight(textTheme.bodySmall!);
                  final detailsHeight =
                      2 * lineHeight(titleStyle) +
                      labelHeight +
                      lineHeight(textTheme.titleSmall!) +
                      math.max(18, labelHeight);

                  return GridView.builder(
                    padding: const EdgeInsets.all(padding),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: math.max(1, columns),
                      crossAxisSpacing: spacing,
                      mainAxisSpacing: spacing,
                      mainAxisExtent:
                          ProductCard.thumbnailHeight + 32 + detailsHeight,
                    ),
                    itemCount: state.products.length,
                    itemBuilder: (context, index) {
                      final product = state.products[index];
                      return ProductCard(
                        key: ValueKey(product.id),
                        product: product,
                      );
                    },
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

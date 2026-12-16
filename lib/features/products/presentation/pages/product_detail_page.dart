import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/formatting/vnd_price.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../cart/presentation/bloc/cart_event.dart';
import '../../../cart/presentation/bloc/cart_state.dart';
import '../../../cart/presentation/widgets/cart_badge_button.dart';
import '../../../favorites/presentation/widgets/favorite_button.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../cubit/product_detail_cubit.dart';
import '../widgets/image_carousel.dart';

class ProductDetailPage extends StatelessWidget {
  const ProductDetailPage({
    super.key,
    required this.id,
    required this.repository,
  });

  final int id;
  final ProductRepository repository;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product details'),
        actions: const [CartBadgeButton()],
      ),
      body: SafeArea(
        top: false,
        child: BlocProvider(
          create: (_) => ProductDetailCubit(repository: repository, id: id),
          child: BlocBuilder<ProductDetailCubit, ProductDetailState>(
            builder: (context, state) => switch (state) {
              ProductDetailLoading() => const LoadingView(
                message: 'Loading product…',
              ),
              ProductDetailSuccess(:final product) => _ProductBody(
                product: product,
              ),
              ProductDetailFailure(failure: ServerFailure(statusCode: 404)) =>
                const ErrorView(message: 'Product not found'),
              ProductDetailFailure(:final failure) => ErrorView.fromFailure(
                failure,
                onRetry: context.read<ProductDetailCubit>().retry,
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _ProductBody extends StatelessWidget {
  const _ProductBody({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final image = AspectRatio(
      aspectRatio: 4 / 3,
      child: ImageCarousel(
        imageUrls: product.imageUrls.isEmpty
            ? [product.thumbnail]
            : product.imageUrls,
        stock: product.stock,
      ),
    );
    final info = _ProductInfo(product: product);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: constraints.maxWidth >= 600
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: image),
                      const SizedBox(width: 24),
                      Expanded(child: info),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [image, const SizedBox(height: 20), info],
                  ),
          ),
        ),
      ),
    );
  }
}

class _ProductInfo extends StatelessWidget {
  const _ProductInfo({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brand = product.brand;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(product.title, style: theme.textTheme.headlineSmall),
            ),
            FavoriteButton(product: product),
          ],
        ),
        if (brand != null && brand.trim().isNotEmpty)
          Text(brand, style: theme.textTheme.titleMedium),
        Text(product.category, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 12),
        Text(formatVnd(product.price), style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            Text('Rating ${product.rating.toStringAsFixed(1)} / 5'),
            Text('Stock ${product.stock}'),
          ],
        ),
        const SizedBox(height: 16),
        _AddToCartButton(product: product),
        const SizedBox(height: 20),
        Text(product.description, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

class _AddToCartButton extends StatelessWidget {
  const _AddToCartButton({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CartBloc, CartState>(
      listenWhen: (previous, current) =>
          previous.status == CartStatus.ready &&
          (current.itemForProduct(product.id)?.quantity ?? 0) >
              (previous.itemForProduct(product.id)?.quantity ?? 0),
      listener: (context, state) {
        if (ModalRoute.isCurrentOf(context) != true) return;
        final messenger = ScaffoldMessenger.of(context);
        final router = GoRouter.of(context);
        messenger
          ..removeCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: const Text('Added to cart'),
              action: SnackBarAction(
                label: 'View cart',
                onPressed: () {
                  if (router.state.uri.path != AppRoutes.cart) {
                    router.push(AppRoutes.cart);
                  }
                },
              ),
            ),
          );
      },
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.itemForProduct(product.id) !=
              current.itemForProduct(product.id),
      builder: (context, state) {
        final item = state.itemForProduct(product.id);
        final quantity = item?.quantity ?? 0;
        final canAdd =
            state.status == CartStatus.ready &&
            quantity < product.stock &&
            quantity < (item?.stockLimit ?? product.stock);
        return AppButton(
          label: quantity == 0 ? 'Add to cart' : 'In cart ($quantity)',
          onPressed: canAdd
              ? () => context.read<CartBloc>().add(CartItemAdded(product))
              : null,
        );
      },
    );
  }
}

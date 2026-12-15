import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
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
      appBar: AppBar(title: const Text('Product details')),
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
        Text(product.title, style: theme.textTheme.headlineSmall),
        if (brand != null && brand.trim().isNotEmpty)
          Text(brand, style: theme.textTheme.titleMedium),
        Text(product.category, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 12),
        Text(
          '${product.price.toStringAsFixed(0)} ₫',
          style: theme.textTheme.titleLarge,
        ),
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
        AppButton(
          label: 'Add to cart',
          onPressed: product.stock == 0
              ? null
              : () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Cart is coming soon')),
                ),
        ),
        const SizedBox(height: 20),
        Text(product.description, style: theme.textTheme.bodyLarge),
      ],
    );
  }
}

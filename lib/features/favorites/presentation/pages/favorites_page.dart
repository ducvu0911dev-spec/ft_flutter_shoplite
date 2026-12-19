import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../products/presentation/widgets/product_card.dart';
import '../bloc/favorites_bloc.dart';
import '../bloc/favorites_event.dart';
import '../bloc/favorites_state.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: BlocBuilder<FavoritesBloc, FavoritesState>(
              builder: (context, state) {
                if (state.status == FavoritesStatus.loading) {
                  return const LoadingView(message: 'Loading favorites…');
                }
                if (state.status == FavoritesStatus.failure) {
                  return ErrorView.fromFailure(
                    state.failure!,
                    onRetry: () => context.read<FavoritesBloc>().add(
                      const FavoritesStarted(),
                    ),
                  );
                }
                if (state.items.isEmpty) {
                  return EmptyView(
                    icon: Icons.favorite_border,
                    message: 'You have no favorites yet.',
                    action: AppButton(
                      label: 'Browse products',
                      onPressed: () => context.go(AppRoutes.home),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.items.length,
                  itemBuilder: (context, index) {
                    final product = state.items[index];
                    return ProductCard(
                      key: ValueKey(product.id),
                      product: product,
                      onTap: () =>
                          context.push(AppRoutes.productPath(product.id)),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

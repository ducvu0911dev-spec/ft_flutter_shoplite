import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../products/domain/entities/product.dart';
import '../bloc/favorites_bloc.dart';
import '../bloc/favorites_event.dart';
import '../bloc/favorites_state.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      FavoritesBloc,
      FavoritesState,
      ({bool ready, bool selected})
    >(
      selector: (state) => (
        ready: state.status == FavoritesStatus.ready,
        selected: state.isFavorite(product.id),
      ),
      builder: (context, selection) => IconButton(
        tooltip: selection.selected
            ? 'Remove from favorites'
            : 'Add to favorites',
        isSelected: selection.selected,
        icon: const Icon(Icons.favorite_border),
        selectedIcon: Icon(
          Icons.favorite,
          color: Theme.of(context).colorScheme.primary,
        ),
        onPressed: selection.ready
            ? () => context.read<FavoritesBloc>().add(FavoriteToggled(product))
            : null,
      ),
    );
  }
}

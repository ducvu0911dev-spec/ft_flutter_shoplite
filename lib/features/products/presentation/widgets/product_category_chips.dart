import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/product_bloc.dart';
import '../bloc/product_event.dart';
import '../bloc/product_state.dart';

class ProductCategoryChips extends StatelessWidget {
  const ProductCategoryChips({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProductBloc, ProductState>(
      buildWhen: (previous, current) =>
          previous.categories != current.categories ||
          previous.selectedCategory != current.selectedCategory,
      builder: (context, state) {
        final labelSize = Theme.of(context).textTheme.labelLarge!.fontSize!;
        final labelHeight = MediaQuery.textScalerOf(context).scale(labelSize);

        return SizedBox(
          height: 36 + labelHeight,
          child: ListView.builder(
            primary: false,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: state.categories.length + 1,
            itemBuilder: (context, index) {
              final category = index == 0 ? null : state.categories[index - 1];
              final slug = category?.slug;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  key: ValueKey(slug ?? ''),
                  label: Text(category?.displayName ?? 'All'),
                  selected: state.selectedCategory == slug,
                  onSelected: (selected) {
                    if (slug == null && !selected) return;
                    context.read<ProductBloc>().add(
                      CategorySelected(selected ? slug : null),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}

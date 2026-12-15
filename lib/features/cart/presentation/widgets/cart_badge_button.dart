import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../bloc/cart_bloc.dart';
import '../bloc/cart_state.dart';

class CartBadgeButton extends StatelessWidget {
  const CartBadgeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Open cart',
      onPressed: () => context.push(AppRoutes.cart),
      icon: BlocSelector<CartBloc, CartState, int>(
        selector: (state) => state.totalQuantity,
        builder: (context, quantity) => Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(Icons.shopping_cart_outlined),
            PositionedDirectional(
              top: -4,
              end: -4,
              child: Badge(
                isLabelVisible: quantity > 0,
                label: Text(quantity > 99 ? '99+' : '$quantity'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

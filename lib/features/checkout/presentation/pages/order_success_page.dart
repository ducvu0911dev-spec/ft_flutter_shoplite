import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/formatting/vnd_price.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/order_confirmation.dart';

class OrderSuccessPage extends StatelessWidget {
  const OrderSuccessPage({super.key, required this.confirmation});

  final OrderConfirmation confirmation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final count = confirmation.itemCount;
    return Scaffold(
      appBar: AppBar(title: const Text('Order confirmation')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 48,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text('Order placed', style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 16),
                  Text('Order #${confirmation.orderId}'),
                  Text(count == 1 ? '1 item' : '$count items'),
                  Text(
                    'Total ${formatVndHundredths(confirmation.totalInHundredths)}',
                  ),
                  Text('Shipping to ${confirmation.shippingName}'),
                  const SizedBox(height: 24),
                  AppButton(
                    label: 'Continue shopping',
                    onPressed: () => context.go(AppRoutes.home),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

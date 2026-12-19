import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/formatting/vnd_price.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/widgets/loading_view.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../cart/presentation/bloc/cart_bloc.dart';
import '../../../cart/presentation/bloc/cart_event.dart';
import '../../../cart/presentation/bloc/cart_state.dart';
import '../../domain/entities/place_order_request.dart';
import '../../domain/entities/shipping_details.dart';
import '../bloc/checkout_bloc.dart';
import '../bloc/checkout_event.dart';
import '../bloc/checkout_state.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static final _phonePattern = RegExp(r'^[0-9]{8,15}$');

  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _phoneFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _cityFocus = FocusNode();
  bool _clearingCart = false;
  CartClearFailure? _cartClearFailure;

  @override
  void initState() {
    super.initState();
    context.read<CheckoutBloc>().add(const CheckoutStarted());
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _city.dispose();
    _phoneFocus.dispose();
    _addressFocus.dispose();
    _cityFocus.dispose();
    super.dispose();
  }

  void _submit() {
    final checkout = context.read<CheckoutBloc>();
    final cart = context.read<CartBloc>().state;
    final user = context.read<AuthBloc>().state.user;
    if (checkout.state.status == CheckoutStatus.submitting ||
        checkout.state.status == CheckoutStatus.success ||
        cart.items.isEmpty ||
        user == null ||
        !_formKey.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    checkout.add(
      OrderPlaced(
        PlaceOrderRequest(
          userId: user.id,
          items: [
            for (final item in cart.items)
              OrderItem(productId: item.productId, quantity: item.quantity),
          ],
          shipping: ShippingDetails(
            fullName: _name.text.trim(),
            phone: _phone.text,
            address: _address.text.trim(),
            city: _city.text.trim(),
          ),
          totalInHundredths: cart.grandTotalInHundredths,
        ),
      ),
    );
  }

  void _clearCartAndFinish() {
    if (_clearingCart) return;
    final userId = context.read<CheckoutBloc>().state.userId;
    if (userId == null || userId != context.read<AuthBloc>().state.user?.id) {
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _clearingCart = true;
      _cartClearFailure = null;
    });
    context.read<CartBloc>().add(
      CartCleared(
        onComplete: (cleared) {
          if (!mounted || userId != context.read<AuthBloc>().state.user?.id) {
            return;
          }
          if (cleared) {
            context.go(AppRoutes.orderSuccess);
            return;
          }
          setState(() {
            _clearingCart = false;
            _cartClearFailure = const CartClearFailure();
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CheckoutBloc, CheckoutState>(
      listener: (context, state) {
        if (state.status == CheckoutStatus.success) {
          _clearCartAndFinish();
        }
      },
      child: BlocBuilder<CheckoutBloc, CheckoutState>(
        builder: (context, state) {
          final submitting = state.status == CheckoutStatus.submitting;
          final placed = state.status == CheckoutStatus.success;
          final busy = submitting || _clearingCart;
          final failure = state.failure ?? _cartClearFailure;
          return PopScope(
            canPop: !busy,
            child: BlocBuilder<CartBloc, CartState>(
              builder: (context, cart) => Scaffold(
                appBar: AppBar(
                  title: const Text('Checkout'),
                  automaticallyImplyLeading: !busy,
                ),
                body: SafeArea(
                  top: false,
                  child: _buildBody(cart, busy: busy, placed: placed),
                ),
                bottomNavigationBar: cart.items.isEmpty
                    ? null
                    : SafeArea(
                        top: false,
                        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        child: Align(
                          heightFactor: 1,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 608),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (failure != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: Semantics(
                                      liveRegion: true,
                                      child: Text(
                                        failure.message,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                                AppButton(
                                  label: switch (failure) {
                                    CartClearFailure() => 'Retry clearing cart',
                                    AppFailure(isRecoverable: true) => 'Retry',
                                    _ => 'Place order',
                                  },
                                  onPressed: failure?.isRecoverable == false
                                      ? null
                                      : placed
                                      ? _clearCartAndFinish
                                      : _submit,
                                  isLoading: busy,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(
    CartState cart, {
    required bool busy,
    required bool placed,
  }) {
    if (cart.status == CartStatus.loading) {
      return const LoadingView(message: 'Loading cart…');
    }
    if (cart.status == CartStatus.failure) {
      return ErrorView.fromFailure(
        cart.failure!,
        onRetry: () => context.read<CartBloc>().add(const CartStarted()),
      );
    }
    if (cart.items.isEmpty && !busy) {
      return EmptyView(
        icon: Icons.shopping_cart_outlined,
        message: 'Your cart is empty.',
        action: AppButton(
          label: 'Browse products',
          onPressed: () => context.go(AppRoutes.home),
        ),
      );
    }
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: _buildForm(cart, editable: !busy && !placed),
        ),
      ),
    );
  }

  Widget _buildForm(CartState cart, {required bool editable}) {
    final textTheme = Theme.of(context).textTheme;
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Shipping details', style: textTheme.titleLarge),
          const SizedBox(height: 12),
          _field(
            label: 'Full name',
            controller: _name,
            enabled: editable,
            nextFocus: _phoneFocus,
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Phone',
            controller: _phone,
            enabled: editable,
            focus: _phoneFocus,
            nextFocus: _addressFocus,
            keyboardType: TextInputType.phone,
            validator: (value) =>
                _phonePattern.hasMatch(value) ? null : 'Enter 8–15 digits.',
          ),
          const SizedBox(height: 12),
          _field(
            label: 'Address',
            controller: _address,
            enabled: editable,
            focus: _addressFocus,
            nextFocus: _cityFocus,
            keyboardType: TextInputType.streetAddress,
          ),
          const SizedBox(height: 12),
          _field(
            label: 'City',
            controller: _city,
            enabled: editable,
            focus: _cityFocus,
          ),
          const SizedBox(height: 24),
          Text('Order summary', style: textTheme.titleLarge),
          const SizedBox(height: 8),
          for (final item in cart.items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: _amountRow(
                '${item.title} × ${item.quantity}',
                item.lineTotalInHundredths,
              ),
            ),
          const Divider(),
          _amountRow(
            'Grand total',
            cart.grandTotalInHundredths,
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: 16),
          const Text('Cash on delivery'),
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required bool enabled,
    FocusNode? focus,
    FocusNode? nextFocus,
    TextInputType? keyboardType,
    String? Function(String value)? validator,
  }) => TextFormField(
    controller: controller,
    enabled: enabled,
    focusNode: focus,
    keyboardType: keyboardType,
    textInputAction: nextFocus == null
        ? TextInputAction.done
        : TextInputAction.next,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator: (value) {
      if (value == null || value.trim().isEmpty) return 'Required';
      return validator?.call(value);
    },
    onFieldSubmitted: (_) {
      if (nextFocus == null) {
        _submit();
      } else {
        nextFocus.requestFocus();
      }
    },
  );

  Widget _amountRow(String label, int amount, {TextStyle? style}) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: Text(label, style: style)),
      const SizedBox(width: 12),
      Flexible(
        child: Text(
          formatVndHundredths(amount),
          textAlign: TextAlign.end,
          style: style,
        ),
      ),
    ],
  );
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shoplite/core/error/app_failure.dart';
import 'package:shoplite/features/checkout/domain/entities/order_confirmation.dart';
import 'package:shoplite/features/checkout/domain/entities/place_order_request.dart';
import 'package:shoplite/features/checkout/domain/entities/shipping_details.dart';
import 'package:shoplite/features/checkout/presentation/bloc/checkout_bloc.dart';
import 'package:shoplite/features/checkout/presentation/bloc/checkout_event.dart';
import 'package:shoplite/features/checkout/presentation/bloc/checkout_state.dart';

import '../../../../support/fake_order_repository.dart';

void main() {
  final request = PlaceOrderRequest(
    userId: 7,
    items: const [OrderItem(productId: 1, quantity: 2)],
    shipping: const ShippingDetails(
      fullName: 'Alex Nguyen',
      phone: '0123456789',
      address: '100 Example Street',
      city: 'Example City',
    ),
    totalInHundredths: 1998,
  );
  const confirmation = OrderConfirmation(
    orderId: 91,
    itemCount: 2,
    totalInHundredths: 1998,
    shippingName: 'Alex Nguyen',
  );

  test('drops duplicate orders while submitting and resets on start', () async {
    final pending = Completer<OrderConfirmation>();
    final repository = FakeOrderRepository(onPlaceOrder: (_) => pending.future);
    final bloc = CheckoutBloc(repository: repository);
    addTearDown(bloc.close);
    expect(bloc.state.status, CheckoutStatus.idle);

    final submitting = bloc.stream.firstWhere(
      (state) => state.status == CheckoutStatus.submitting,
    );
    bloc
      ..add(OrderPlaced(request))
      ..add(OrderPlaced(request));
    await submitting;
    await Future<void>.delayed(Duration.zero);
    expect(repository.requests, [request]);

    final success = bloc.stream.firstWhere(
      (state) => state.status == CheckoutStatus.success,
    );
    pending.complete(confirmation);
    final result = await success;
    expect(result.confirmation, same(confirmation));
    expect(result.userId, request.userId);
    expect(result.failure, isNull);

    final idle = bloc.stream.first;
    bloc.add(const CheckoutStarted());
    final reset = await idle;
    expect(reset.status, CheckoutStatus.idle);
    expect(reset.confirmation, isNull);
    expect(reset.failure, isNull);
  });

  test('a failed request leaves checkout ready to retry', () async {
    const failure = NetworkFailure();
    var attempts = 0;
    final repository = FakeOrderRepository(
      onPlaceOrder: (_) async {
        if (++attempts == 1) throw failure;
        return confirmation;
      },
    );
    final bloc = CheckoutBloc(repository: repository);
    addTearDown(bloc.close);
    final states = bloc.stream.take(4).toList();

    final failureState = bloc.stream.firstWhere(
      (state) => state.status == CheckoutStatus.failure,
    );
    bloc.add(OrderPlaced(request));
    final failed = await failureState;
    expect(failed.failure, same(failure));
    expect(failed.confirmation, isNull);

    bloc.add(OrderPlaced(request));
    final result = await states;
    expect(result.map((state) => state.status), [
      CheckoutStatus.submitting,
      CheckoutStatus.failure,
      CheckoutStatus.submitting,
      CheckoutStatus.success,
    ]);
    expect(result.last.failure, isNull);
    expect(result.last.confirmation, same(confirmation));
    expect(repository.requests, [request, request]);
  });
}

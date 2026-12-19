import 'package:bloc/bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';

import '../../../../core/error/app_error_reporter.dart';
import '../../domain/repositories/order_repository.dart';
import 'checkout_event.dart';
import 'checkout_state.dart';

final class CheckoutBloc extends Bloc<CheckoutEvent, CheckoutState> {
  CheckoutBloc({required OrderRepository repository})
    : _repository = repository,
      super(const CheckoutState.idle()) {
    on<CheckoutEvent>(_onEvent, transformer: droppable());
  }

  final OrderRepository _repository;

  Future<void> _onEvent(
    CheckoutEvent event,
    Emitter<CheckoutState> emit,
  ) async {
    switch (event) {
      case CheckoutStarted():
        emit(const CheckoutState.idle());
      case OrderPlaced(:final request):
        if (state.status == CheckoutStatus.success || request.items.isEmpty) {
          return;
        }
        emit(const CheckoutState.submitting());
        try {
          final confirmation = await _repository.placeOrder(request);
          if (!emit.isDone) {
            emit(CheckoutState.success(confirmation, request.userId));
          }
        } catch (error, stackTrace) {
          final failure = reportUnexpectedFailure(error, stackTrace);
          if (!emit.isDone) emit(CheckoutState.failure(failure));
        }
    }
  }
}

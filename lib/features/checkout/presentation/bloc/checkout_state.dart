import '../../../../core/error/app_failure.dart';
import '../../domain/entities/order_confirmation.dart';

enum CheckoutStatus { idle, submitting, success, failure }

final class CheckoutState {
  const CheckoutState.idle() : this._(CheckoutStatus.idle);

  const CheckoutState.submitting() : this._(CheckoutStatus.submitting);

  const CheckoutState.success(OrderConfirmation confirmation, int userId)
    : this._(
        CheckoutStatus.success,
        confirmation: confirmation,
        userId: userId,
      );

  const CheckoutState.failure(AppFailure failure)
    : this._(CheckoutStatus.failure, failure: failure);

  const CheckoutState._(
    this.status, {
    this.confirmation,
    this.userId,
    this.failure,
  });

  final CheckoutStatus status;
  final OrderConfirmation? confirmation;
  final int? userId;
  final AppFailure? failure;
}

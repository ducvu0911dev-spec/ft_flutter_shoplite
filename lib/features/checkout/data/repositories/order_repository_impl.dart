import '../../domain/entities/order_confirmation.dart';
import '../../domain/entities/place_order_request.dart';
import '../../domain/repositories/order_repository.dart';
import '../datasources/order_remote_data_source.dart';

final class OrderRepositoryImpl implements OrderRepository {
  const OrderRepositoryImpl({required OrderRemoteDataSource remoteDataSource})
    : _remoteDataSource = remoteDataSource;

  final OrderRemoteDataSource _remoteDataSource;

  @override
  Future<OrderConfirmation> placeOrder(PlaceOrderRequest request) async {
    final response = await _remoteDataSource.placeOrder(request);
    return response.toEntity(request);
  }
}

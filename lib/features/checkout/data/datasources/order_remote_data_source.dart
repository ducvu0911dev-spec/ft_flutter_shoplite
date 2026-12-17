import 'package:dio/dio.dart';

import '../../../../core/network/base_remote_data_source.dart';
import '../../domain/entities/place_order_request.dart';
import '../models/order_confirmation_dto.dart';

final class OrderRemoteDataSource extends BaseRemoteDataSource {
  const OrderRemoteDataSource(this._dio);

  static const _placeOrderPath = 'carts/add';

  final Dio _dio;

  Future<OrderConfirmationDto> placeOrder(PlaceOrderRequest request) =>
      guard(() async {
        final response = await _dio.post<Object?>(
          _placeOrderPath,
          data: {
            'userId': request.userId,
            'products': [
              for (final item in request.items)
                {'id': item.productId, 'quantity': item.quantity},
            ],
          },
        );
        return OrderConfirmationDto.fromJson(response.data);
      });
}

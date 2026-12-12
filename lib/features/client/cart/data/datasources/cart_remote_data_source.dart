
import 'package:dio/dio.dart';

import 'package:qitai/features/client/cart/data/datasources/guest_token_storage.dart';
import 'package:qitai/features/client/cart/data/models/cart_model.dart';

class CartRemoteDataSource {
  CartRemoteDataSource({
    required Dio dio,
    required GuestTokenStorage guestTokenStorage,
  })  : _dio = dio,
        _guestTokenStorage = guestTokenStorage;

  final Dio _dio;
  final GuestTokenStorage _guestTokenStorage;

  static const String _cartPath = '/cart';
  static const String _cartItemsPath = '/cart/items';

  Future<CartModel> getCart({
    required bool isAuthenticated,
  }) async {
    final headers = await _buildHeaders(
      isAuthenticated: isAuthenticated,
    );

    final response = await _dio.get<Map<String, dynamic>>(
      _cartPath,
      options: Options(headers: headers),
    );

    return CartModel.fromJson(response.data!);
  }

  Future<CartModel> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    if (productId <= 0) {
      throw ArgumentError.value(
        productId,
        'productId',
        'Must be greater than zero',
      );
    }

    if (quantity <= 0) {
      throw ArgumentError.value(
        quantity,
        'quantity',
        'Must be greater than zero',
      );
    }

    final headers = await _buildHeaders(
      isAuthenticated: isAuthenticated,
    );

    final response = await _dio.post<Map<String, dynamic>>(
      _cartItemsPath,
      data: {
        'product_id': productId,
        'qty': quantity,
      },
      options: Options(headers: headers),
    );

    return CartModel.fromJson(response.data!);
  }

  Future<Map<String, String>> _buildHeaders({
    required bool isAuthenticated,
  }) async {
    // The cart API requires a guest token for both guests and signed-in users.
    // Authenticated requests also receive their Bearer token from AuthInterceptor.
    final guestToken =
        await _guestTokenStorage.getOrCreateToken();

    return {
      'X-Guest-Token': guestToken,
    };
  }
}

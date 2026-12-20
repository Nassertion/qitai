import 'package:dio/dio.dart';

import 'package:qitai/features/client/cart/data/datasources/guest_token_storage.dart';
import 'package:qitai/features/client/cart/data/models/cart_model.dart';

class CartRemoteDataSource {
  CartRemoteDataSource({
    required Dio dio,
    required GuestTokenStorage guestTokenStorage,
  }) : _dio = dio,
       _guestTokenStorage = guestTokenStorage;

  final Dio _dio;
  final GuestTokenStorage _guestTokenStorage;

  static const String _cartPath = '/cart';
  static const String _cartItemsPath = '/cart/items';

  Future<CartModel> getCart({required bool isAuthenticated}) async {
    final headers = await _buildHeaders(isAuthenticated: isAuthenticated);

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

    final headers = await _buildHeaders(isAuthenticated: isAuthenticated);

    final response = await _dio.post<Map<String, dynamic>>(
      _cartItemsPath,
      data: {'product_id': productId, 'qty': quantity},
      options: Options(headers: headers),
    );

    return CartModel.fromJson(response.data!);
  }

  Future<void> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    if (cartItemId <= 0 || productId <= 0 || quantity <= 0) {
      throw ArgumentError(
        'Item ID, product ID, and quantity must be positive.',
      );
    }

    final headers = await _buildHeaders(isAuthenticated: isAuthenticated);
    await _dio.patch<void>(
      '$_cartItemsPath/$cartItemId',
      data: {'product_id': productId, 'qty': quantity},
      options: Options(headers: headers),
    );
  }

  Future<void> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  }) async {
    if (cartItemId <= 0) {
      throw ArgumentError.value(cartItemId, 'cartItemId');
    }
    final headers = await _buildHeaders(isAuthenticated: isAuthenticated);
    await _dio.delete<void>(
      '$_cartItemsPath/$cartItemId',
      options: Options(headers: headers),
    );
  }

  Future<void> clearCart({required bool isAuthenticated}) async {
    final headers = await _buildHeaders(isAuthenticated: isAuthenticated);
    await _dio.delete<void>(
      '$_cartPath/clear',
      options: Options(headers: headers),
    );
  }

  Future<Map<String, String>> _buildHeaders({
    required bool isAuthenticated,
  }) async {
    if (isAuthenticated) {
      return {};
    }

    final guestToken = await _guestTokenStorage.getOrCreateToken();

    return {'X-Guest-Token': guestToken};
  }
}

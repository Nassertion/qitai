import 'package:qitai/features/client/cart/domain/entities/cart.dart';

abstract interface class CartRepository {
  Future<Cart> getCart({
    required bool isAuthenticated,
  });

  Future<Cart> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  });

  Future<Cart> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  });

  Future<Cart> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  });

  Future<Cart> clearCart({required bool isAuthenticated});
}
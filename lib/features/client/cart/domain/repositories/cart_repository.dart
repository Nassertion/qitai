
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
}

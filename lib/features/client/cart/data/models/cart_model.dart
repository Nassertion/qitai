
import 'package:qitai/features/client/cart/data/models/cart_item_model.dart';

class CartModel {
  final int id;
  final int cartId;
  final int itemsCount;
  final int subtotal;
  final List<CartItemModel> items;

  const CartModel({
    required this.id,
    required this.cartId,
    required this.itemsCount,
    required this.subtotal,
    required this.items,
  });

  factory CartModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;

    final itemsJson = data['items'] as List<dynamic>;

    return CartModel(
      id: (data['id'] as num).toInt(),
      cartId: (data['cart_id'] as num).toInt(),
      itemsCount: (data['items_count'] as num).toInt(),
      subtotal: (data['subtotal'] as num).toInt(),
      items: List.unmodifiable(
        itemsJson.map(
          (item) => CartItemModel.fromJson(
            item as Map<String, dynamic>,
          ),
        ),
      ),
    );
  }
}

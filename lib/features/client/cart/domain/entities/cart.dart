
import 'package:qitai/features/client/cart/domain/entities/cart_item.dart';

class Cart {
  final int id;
  final int cartId;
  final int itemsCount;
  final int subtotal;
  final List<CartItem> items;

  Cart({
    required this.id,
    required this.cartId,
    required this.itemsCount,
    required this.subtotal,
    required List<CartItem> items,
  }) : items = List.unmodifiable(items);
}

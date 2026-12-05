
class CartItem {
  final int id;
  final int productId;
  final String name;
  final String sku;
  final String partNumber;
  final int quantity;
  final int unitPrice;
  final int lineTotal;
  final String? imageUrl;
  final int stock;

  const CartItem({
    required this.id,
    required this.productId,
    required this.name,
    required this.sku,
    required this.partNumber,
    required this.quantity,
    required this.unitPrice,
    required this.lineTotal,
    required this.imageUrl,
    required this.stock,
  });
}

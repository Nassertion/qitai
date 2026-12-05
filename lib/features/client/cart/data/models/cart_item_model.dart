
class CartItemModel {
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

  const CartItemModel({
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

  factory CartItemModel.fromJson(Map<String, dynamic> json) {
    return CartItemModel(
      id: (json['id'] as num).toInt(),
      productId: (json['product_id'] as num).toInt(),
      name: json['name'] as String,
      sku: json['sku'] as String,
      partNumber: json['part_number'] as String,
      quantity: (json['qty'] as num).toInt(),
      unitPrice: (json['unit_price'] as num).toInt(),
      lineTotal: (json['line_total'] as num).toInt(),
      imageUrl: json['image'] as String?,
      stock: (json['stock'] as num).toInt(),
    );
  }
}

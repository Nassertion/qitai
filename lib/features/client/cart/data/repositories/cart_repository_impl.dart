import 'package:qitai/features/client/cart/data/datasources/cart_remote_data_source.dart';
import 'package:qitai/features/client/cart/data/models/cart_item_model.dart';
import 'package:qitai/features/client/cart/data/models/cart_model.dart';
import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/domain/entities/cart_item.dart';
import 'package:qitai/features/client/cart/domain/repositories/cart_repository.dart';

class CartRepositoryImpl implements CartRepository {
  final CartRemoteDataSource _dataSource;

  const CartRepositoryImpl(this._dataSource);

  @override
  Future<Cart> getCart({
    required bool isAuthenticated,
  }) async {
    final model = await _dataSource.getCart(
      isAuthenticated: isAuthenticated,
    );

    return _toEntity(model);
  }

  @override
  Future<Cart> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    final model = await _dataSource.addItem(
      productId: productId,
      quantity: quantity,
      isAuthenticated: isAuthenticated,
    );

    return _toEntity(model);
  }

  @override
  Future<Cart> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    await _dataSource.updateItem(
      cartItemId: cartItemId,
      productId: productId,
      quantity: quantity,
      isAuthenticated: isAuthenticated,
    );
    return getCart(isAuthenticated: isAuthenticated);
  }

  @override
  Future<Cart> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  }) async {
    await _dataSource.deleteItem(
      cartItemId: cartItemId,
      isAuthenticated: isAuthenticated,
    );
    return getCart(isAuthenticated: isAuthenticated);
  }

  @override
  Future<Cart> clearCart({required bool isAuthenticated}) async {
    await _dataSource.clearCart(isAuthenticated: isAuthenticated);
    return getCart(isAuthenticated: isAuthenticated);
  }

  Cart _toEntity(CartModel model) {
    return Cart(
      id: model.id,
      cartId: model.cartId,
      itemsCount: model.itemsCount,
      subtotal: model.subtotal,
      items: model.items.map(_toItemEntity).toList(),
    );
  }

  CartItem _toItemEntity(CartItemModel model) {
    return CartItem(
      id: model.id,
      productId: model.productId,
      name: model.name,
      sku: model.sku,
      partNumber: model.partNumber,
      quantity: model.quantity,
      unitPrice: model.unitPrice,
      lineTotal: model.lineTotal,
      imageUrl: model.imageUrl,
      stock: model.stock,
    );
  }
}
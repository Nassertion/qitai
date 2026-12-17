import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'remote_cart_notifier.g.dart';

@Riverpod(keepAlive: true)
class RemoteCart extends _$RemoteCart {
  Future<void> _pendingMutation = Future.value();

  @override
  Future<Cart> build(bool isAuthenticated) {
    return ref
        .read(cartRepositoryProvider)
        .getCart(isAuthenticated: isAuthenticated);
  }

  Future<void> addItem({required int productId, required int quantity}) {
    final operation = _pendingMutation.then((_) async {
      // Complete the initial load first.
      await future;

      if (!ref.mounted) return;

      final updatedCart = await ref
          .read(cartRepositoryProvider)
          .addItem(
            productId: productId,
            quantity: quantity,
            isAuthenticated: isAuthenticated,
          );

      if (!ref.mounted) return;

      state = AsyncData(updatedCart);
    });

    _pendingMutation = operation.catchError((Object _) {
      // Allow subsequent mutations after a failure.
    });

    return operation;
  }

  Future<void> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
  }) {
    return _enqueue(() async {
      final cart = state.requireValue;

      final item = cart.items
          .where((item) => item.id == cartItemId)
          .firstOrNull;

      if (item == null) return null;
      if (quantity == item.quantity) return null;

      if (quantity < 1 || quantity > item.stock) {
        throw RangeError.range(quantity, 1, item.stock, 'quantity');
      }

      if (item.productId != productId) {
        throw StateError('Cart item does not match product.');
      }

      return ref
          .read(cartRepositoryProvider)
          .updateItem(
            cartItemId: cartItemId,
            productId: productId,
            quantity: quantity,
            isAuthenticated: isAuthenticated,
          );
    });
  }

  Future<void> deleteItem({required int cartItemId}) {
    return _enqueue(() async {
      final itemExists = state.requireValue.items.any(
        (item) => item.id == cartItemId,
      );

      if (!itemExists) return null;

      return ref
          .read(cartRepositoryProvider)
          .deleteItem(cartItemId: cartItemId, isAuthenticated: isAuthenticated);
    });
  }

  Future<void> clearCart() {
    return _enqueue(() async {
      if (state.requireValue.items.isEmpty) {
        return null;
      }

      return ref
          .read(cartRepositoryProvider)
          .clearCart(isAuthenticated: isAuthenticated);
    });
  }

  Future<void> _enqueue(Future<Cart?> Function() mutation) {
    final operation = _pendingMutation.then((_) async {
      await future;

      if (!ref.mounted) return;

      final updatedCart = await mutation();

      if (!ref.mounted || updatedCart == null) return;

      state = AsyncData(updatedCart);
    });

    _pendingMutation = operation.catchError((Object _) {
      // Allow subsequent mutations after a failure.
    });

    return operation;
  }

  Future<void> reload() async {
    ref.invalidateSelf();
    await future;
  }
}

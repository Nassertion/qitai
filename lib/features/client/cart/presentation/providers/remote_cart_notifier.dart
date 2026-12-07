
import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'remote_cart_notifier.g.dart';

@riverpod
class RemoteCart extends _$RemoteCart {
  Future<void> _pendingMutation = Future.value();

  @override
  Future<Cart> build(bool isAuthenticated) {
    return ref.read(cartRepositoryProvider).getCart(
      isAuthenticated: isAuthenticated,
    );
  }

  Future<void> addItem({
    required int productId,
    required int quantity,
  }) {
    final operation = _pendingMutation.then((_) async {
      // Finish the initial cart load before applying mutations.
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

    // Keep the queue usable if one operation fails.
    _pendingMutation = operation.catchError((Object _) {});

    return operation;
  }

  Future<void> reload() async {
    ref.invalidateSelf();
    await future;
  }
}

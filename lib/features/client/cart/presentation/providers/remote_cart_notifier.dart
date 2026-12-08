
import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'remote_cart_notifier.g.dart';

@Riverpod(keepAlive: true)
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

  Future<void> reload() async {
    ref.invalidateSelf();
    await future;
  }
}

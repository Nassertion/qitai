
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/domain/entities/cart_item.dart';
import 'package:qitai/features/client/cart/domain/repositories/cart_repository.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:qitai/features/client/cart/presentation/providers/remote_cart_notifier.dart';

class FakeCartRepository implements CartRepository {
  bool? lastAuthentication;
  int? lastProductId;
  int? lastQuantity;
  int getCalls = 0;
  int addCalls = 0;
  bool failNextAdd = false;
  bool failNextUpdate = false;
  bool failNextDelete = false;
  int updateCalls = 0;
  int deleteCalls = 0;
  int clearCalls = 0;
  int? lastCartItemId;
  Cart? serverCart;

  Cart get emptyCart =>
      Cart(id: 5, cartId: 5, itemsCount: 0, subtotal: 0, items: []);

  Cart get populatedCart => Cart(
    id: 5,
    cartId: 5,
    itemsCount: 1,
    subtotal: 120,
    items: [
      const CartItem(
        id: 5,
        productId: 3,
        name: 'فحمات أمامية',
        sku: 'BRAKE-PADS-FRONT-001',
        partNumber: 'BP-F-001',
        quantity: 1,
        unitPrice: 120,
        lineTotal: 120,
        imageUrl: null,
        stock: 25,
      ),
    ],
  );

  @override
  Future<Cart> getCart({required bool isAuthenticated}) async {
    getCalls++;
    lastAuthentication = isAuthenticated;
    return serverCart ?? emptyCart;
  }

  @override
  Future<Cart> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    updateCalls++;
    lastCartItemId = cartItemId;
    lastQuantity = quantity;

    if (failNextUpdate) {
      failNextUpdate = false;
      throw StateError('Failed to update');
    }

    serverCart = Cart(
      id: 5,
      cartId: 5,
      itemsCount: quantity,
      subtotal: quantity * 120,
      items: [
        CartItem(
          id: cartItemId,
          productId: productId,
          name: 'فحمات أمامية',
          sku: 'BRAKE-PADS-FRONT-001',
          partNumber: 'BP-F-001',
          quantity: quantity,
          unitPrice: 120,
          lineTotal: quantity * 120,
          imageUrl: null,
          stock: 25,
        ),
      ],
    );

    return serverCart!;
  }

  @override
  Future<Cart> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  }) async {
    deleteCalls++;
    lastCartItemId = cartItemId;

    if (failNextDelete) {
      failNextDelete = false;
      throw StateError('Failed to delete');
    }

    serverCart = emptyCart;
    return serverCart!;
  }

  @override
  Future<Cart> clearCart({required bool isAuthenticated}) async {
    clearCalls++;
    serverCart = emptyCart;
    return serverCart!;
  }

  @override
  Future<Cart> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    addCalls++;
    lastProductId = productId;
    lastQuantity = quantity;
    lastAuthentication = isAuthenticated;

    if (failNextAdd) {
      failNextAdd = false;
      throw StateError('Failed to add item');
    }

    serverCart = populatedCart;
    return populatedCart;
  }
}

void main() {
  late FakeCartRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeCartRepository();

    container = ProviderContainer(
      overrides: [cartRepositoryProvider.overrideWith((ref) => repository)],
    );
  });

  tearDown(() {
    container.dispose();
  });

  group('RemoteCart', () {
    test('loads guest cart from repository', () async {
      final subscription = container.listen(
        remoteCartProvider(false),
        (_, _) {},
      );
      addTearDown(subscription.close);

      final cart = await container.read(remoteCartProvider(false).future);

      expect(cart.items, isEmpty);
      expect(cart.subtotal, 0);
      expect(repository.getCalls, 1);
      expect(repository.lastAuthentication, false);
    });

    test('loads authenticated cart', () async {
      final subscription = container.listen(
        remoteCartProvider(true),
        (_, _) {},
      );
      addTearDown(subscription.close);

      await container.read(remoteCartProvider(true).future);

      expect(repository.lastAuthentication, true);
    });

    test('addItem updates cart state after success', () async {
      final subscription = container.listen(
        remoteCartProvider(false),
        (_, _) {},
      );
      addTearDown(subscription.close);

      await container.read(remoteCartProvider(false).future);

      await container
          .read(remoteCartProvider(false).notifier)
          .addItem(productId: 3, quantity: 1);

      final cart = container.read(remoteCartProvider(false)).requireValue;

      expect(repository.addCalls, 1);
      expect(repository.lastProductId, 3);
      expect(repository.lastQuantity, 1);
      expect(repository.lastAuthentication, false);
      expect(cart.itemsCount, 1);
      expect(cart.subtotal, 120);
      expect(cart.items.first.productId, 3);
    });

    test('addItem works without an active listener', () async {
      await container
          .read(remoteCartProvider(false).notifier)
          .addItem(productId: 3, quantity: 1);

      final cart = container.read(remoteCartProvider(false)).requireValue;

      expect(repository.getCalls, 1);
      expect(repository.addCalls, 1);
      expect(cart.itemsCount, 1);
      expect(cart.subtotal, 120);
    });

    test('failed add preserves previous cart', () async {
      final subscription = container.listen(
        remoteCartProvider(false),
        (_, _) {},
      );
      addTearDown(subscription.close);

      await container.read(remoteCartProvider(false).future);

      repository.failNextAdd = true;

      await expectLater(
        container
            .read(remoteCartProvider(false).notifier)
            .addItem(productId: 3, quantity: 1),
        throwsStateError,
      );

      final cart = container.read(remoteCartProvider(false)).requireValue;

      expect(cart.items, isEmpty);
      expect(cart.subtotal, 0);
    });

    test('updateItem sends absolute quantity using cart item ID', () async {
      final notifier = container.read(remoteCartProvider(false).notifier);

      await notifier.addItem(productId: 3, quantity: 1);
      await notifier.updateItem(cartItemId: 5, productId: 3, quantity: 2);

      final cart = container.read(remoteCartProvider(false)).requireValue;

      expect(repository.updateCalls, 1);
      expect(repository.lastCartItemId, 5);
      expect(repository.lastQuantity, 2);
      expect(cart.items.single.quantity, 2);
      expect(cart.subtotal, 240);
    });

    test('failed update preserves previous cart', () async {
      final notifier = container.read(remoteCartProvider(false).notifier);

      await notifier.addItem(productId: 3, quantity: 1);
      repository.failNextUpdate = true;

      await expectLater(
        notifier.updateItem(cartItemId: 5, productId: 3, quantity: 2),
        throwsStateError,
      );

      expect(
        container
            .read(remoteCartProvider(false))
            .requireValue
            .items
            .single
            .quantity,
        1,
      );
    });

    test('quantity beyond stock is rejected before API call', () async {
      final notifier = container.read(remoteCartProvider(false).notifier);

      await notifier.addItem(productId: 3, quantity: 1);

      await expectLater(
        notifier.updateItem(cartItemId: 5, productId: 3, quantity: 26),
        throwsRangeError,
      );

      expect(repository.updateCalls, 0);
    });

    test('deleteItem removes product by item ID', () async {
      final notifier = container.read(remoteCartProvider(false).notifier);

      await notifier.addItem(productId: 3, quantity: 1);
      await notifier.deleteItem(cartItemId: 5);

      expect(repository.deleteCalls, 1);
      expect(repository.lastCartItemId, 5);
      expect(
        container.read(remoteCartProvider(false)).requireValue.items,
        isEmpty,
      );
    });

    test('failed delete preserves item and subtotal', () async {
      final notifier = container.read(remoteCartProvider(false).notifier);

      await notifier.addItem(productId: 3, quantity: 1);
      repository.failNextDelete = true;

      await expectLater(
        notifier.deleteItem(cartItemId: 5),
        throwsStateError,
      );

      final cart = container.read(remoteCartProvider(false)).requireValue;

      expect(repository.deleteCalls, 1);
      expect(cart.items.single.id, 5);
      expect(cart.items.single.quantity, 1);
      expect(cart.subtotal, 120);
    });

    test('delete can retry successfully after failure', () async {
      final notifier = container.read(remoteCartProvider(false).notifier);

      await notifier.addItem(productId: 3, quantity: 1);
      repository.failNextDelete = true;

      await expectLater(
        notifier.deleteItem(cartItemId: 5),
        throwsStateError,
      );

      await notifier.deleteItem(cartItemId: 5);

      final cart = container.read(remoteCartProvider(false)).requireValue;

      expect(repository.deleteCalls, 2);
      expect(cart.items, isEmpty);
      expect(cart.subtotal, 0);
    });

    test('clearCart removes all products', () async {
      final notifier = container.read(remoteCartProvider(false).notifier);

      await notifier.addItem(productId: 3, quantity: 1);
      await notifier.clearCart();

      expect(repository.clearCalls, 1);
      expect(
        container.read(remoteCartProvider(false)).requireValue.items,
        isEmpty,
      );
    });

    test('reload fetches cart again', () async {
      final subscription = container.listen(
        remoteCartProvider(false),
        (_, _) {},
      );
      addTearDown(subscription.close);

      await container.read(remoteCartProvider(false).future);

      await container.read(remoteCartProvider(false).notifier).reload();

      expect(repository.getCalls, 2);
    });
  });
}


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

  Cart get emptyCart => Cart(
        id: 5,
        cartId: 5,
        itemsCount: 0,
        subtotal: 0,
        items: [],
      );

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
  Future<Cart> getCart({
    required bool isAuthenticated,
  }) async {
    getCalls++;
    lastAuthentication = isAuthenticated;
    return emptyCart;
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

    return populatedCart;
  }
}

void main() {
  late FakeCartRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeCartRepository();

    container = ProviderContainer(
      overrides: [
        cartRepositoryProvider.overrideWith(
          (ref) => repository,
        ),
      ],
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

      final cart = await container.read(
        remoteCartProvider(false).future,
      );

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

      await container.read(
        remoteCartProvider(true).future,
      );

      expect(repository.lastAuthentication, true);
    });

    test('addItem updates cart state after success', () async {
      final subscription = container.listen(
        remoteCartProvider(false),
        (_, _) {},
      );
      addTearDown(subscription.close);

      await container.read(
        remoteCartProvider(false).future,
      );

      await container
          .read(remoteCartProvider(false).notifier)
          .addItem(
            productId: 3,
            quantity: 1,
          );

      final cart = container.read(
        remoteCartProvider(false),
      ).requireValue;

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
          .addItem(
            productId: 3,
            quantity: 1,
          );

      final cart = container.read(
        remoteCartProvider(false),
      ).requireValue;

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

      await container.read(
        remoteCartProvider(false).future,
      );

      repository.failNextAdd = true;

      await expectLater(
        container
            .read(remoteCartProvider(false).notifier)
            .addItem(
              productId: 3,
              quantity: 1,
            ),
        throwsStateError,
      );

      final cart = container.read(
        remoteCartProvider(false),
      ).requireValue;

      expect(cart.items, isEmpty);
      expect(cart.subtotal, 0);
    });

    test('reload fetches cart again', () async {
      final subscription = container.listen(
        remoteCartProvider(false),
        (_, _) {},
      );
      addTearDown(subscription.close);

      await container.read(
        remoteCartProvider(false).future,
      );

      await container
          .read(remoteCartProvider(false).notifier)
          .reload();

      expect(repository.getCalls, 2);
    });
  });
}

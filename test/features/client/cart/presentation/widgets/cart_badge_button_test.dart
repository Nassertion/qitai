
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/domain/entities/cart_item.dart';
import 'package:qitai/features/client/cart/domain/repositories/cart_repository.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:qitai/features/client/cart/presentation/providers/remote_cart_notifier.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_badge_button.dart';

class FakeBadgeCartRepository implements CartRepository {
  Cart currentCart = _cart([]);

  @override
  Future<Cart> getCart({required bool isAuthenticated}) async {
    return currentCart;
  }

  @override
  Future<Cart> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    return currentCart;
  }

  @override
  Future<Cart> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    return currentCart;
  }

  @override
  Future<Cart> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  }) async {
    return currentCart;
  }

  @override
  Future<Cart> clearCart({required bool isAuthenticated}) async {
    return currentCart;
  }
}

CartItem _item({
  required int id,
  required int quantity,
}) {
  return CartItem(
    id: id,
    productId: id,
    name: 'منتج $id',
    sku: 'SKU-$id',
    partNumber: 'PART-$id',
    quantity: quantity,
    unitPrice: 100,
    lineTotal: quantity * 100,
    imageUrl: null,
    stock: 50,
  );
}

Cart _cart(List<CartItem> items) {
  return Cart(
    id: 1,
    cartId: 1,
    itemsCount: items.length,
    subtotal: items.fold<int>(
      0,
      (sum, item) => sum + item.lineTotal,
    ),
    items: items,
  );
}

void main() {
  late FakeBadgeCartRepository repository;
  late ProviderContainer container;

  setUp(() {
    repository = FakeBadgeCartRepository();

    container = ProviderContainer(
      overrides: [
        authProvider.overrideWithValue(
          const Unauthenticated(),
        ),
        cartRepositoryProvider.overrideWith(
          (ref) => repository,
        ),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  Future<void> pumpBadge(WidgetTester tester) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: Scaffold(
            body: Center(
              child: CartQuantityBadge(
                child: Icon(Icons.shopping_cart),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  Future<void> refreshBadge(WidgetTester tester) async {
    await container
        .read(remoteCartProvider(false).notifier)
        .reload();

    await tester.pumpAndSettle();
  }

  testWidgets(
    'empty cart does not show a numeric badge',
    (tester) async {
      repository.currentCart = _cart([]);

      await pumpBadge(tester);

      expect(
        find.byIcon(Icons.shopping_cart),
        findsOneWidget,
      );

      expect(find.text('1'), findsNothing);
      expect(find.text('0'), findsNothing);
    },
  );

  testWidgets(
    'one product with quantity five displays one',
    (tester) async {
      repository.currentCart = _cart([
        _item(id: 10, quantity: 5),
      ]);

      await pumpBadge(tester);

      expect(find.text('1'), findsOneWidget);
      expect(find.text('5'), findsNothing);
    },
  );

  testWidgets(
    'two products display two regardless of quantities',
    (tester) async {
      repository.currentCart = _cart([
        _item(id: 10, quantity: 5),
        _item(id: 20, quantity: 3),
      ]);

      await pumpBadge(tester);

      expect(find.text('2'), findsOneWidget);
      expect(find.text('8'), findsNothing);
    },
  );

  testWidgets(
    'badge updates when product count changes',
    (tester) async {
      repository.currentCart = _cart([
        _item(id: 10, quantity: 1),
      ]);

      await pumpBadge(tester);

      expect(find.text('1'), findsOneWidget);

      // Increase quantity of the same product.
      repository.currentCart = _cart([
        _item(id: 10, quantity: 7),
      ]);

      await refreshBadge(tester);

      // Number of distinct products must remain one.
      expect(find.text('1'), findsOneWidget);
      expect(find.text('7'), findsNothing);

      // Add a different product.
      repository.currentCart = _cart([
        _item(id: 10, quantity: 7),
        _item(id: 20, quantity: 2),
      ]);

      await refreshBadge(tester);

      expect(find.text('2'), findsOneWidget);

      // Delete the second product.
      repository.currentCart = _cart([
        _item(id: 10, quantity: 7),
      ]);

      await refreshBadge(tester);

      expect(find.text('1'), findsOneWidget);

      // Clear the cart.
      repository.currentCart = _cart([]);

      await refreshBadge(tester);

      expect(find.text('1'), findsNothing);
      expect(find.text('2'), findsNothing);
    },
  );
}

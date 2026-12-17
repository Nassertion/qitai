
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/domain/entities/cart_item.dart';
import 'package:qitai/features/client/cart/domain/repositories/cart_repository.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:qitai/features/client/cart/presentation/screens/cart_screen.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_item_widget.dart';

class FakeCartRepository implements CartRepository {
  bool? lastAuthenticated;
  int getCalls = 0;
  bool fail = false;

  @override
  Future<Cart> getCart({required bool isAuthenticated}) async {
    lastAuthenticated = isAuthenticated;
    getCalls++;

    if (fail) throw StateError('Network error');

    return Cart(
      id: 5,
      cartId: 5,
      itemsCount: 1,
      subtotal: 240,
      items: [
        const CartItem(
          id: 6,
          productId: 3,
          name: 'فحمات أمامية',
          sku: 'BRAKE-PADS-FRONT-001',
          partNumber: 'BP-F-001',
          quantity: 2,
          unitPrice: 120,
          lineTotal: 240,
          imageUrl: null,
          stock: 25,
        ),
      ],
    );
  }

  @override
  Future<Cart> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async => getCart(isAuthenticated: isAuthenticated);

  @override
  Future<Cart> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  }) async => getCart(isAuthenticated: isAuthenticated);

  @override
  Future<Cart> clearCart({required bool isAuthenticated}) async =>
      getCart(isAuthenticated: isAuthenticated);

  @override
  Future<Cart> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async => getCart(isAuthenticated: isAuthenticated);
}

void main() {
  late FakeCartRepository repository;

  setUp(() {
    repository = FakeCartRepository();
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    bool authenticated = false,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithValue(
            authenticated
                ? const Authenticated()
                : const Unauthenticated(),
          ),
          cartRepositoryProvider.overrideWith((ref) => repository),
        ],
        child: const MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: CartScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('guest screen displays backend products and subtotal', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(repository.lastAuthenticated, isFalse);
    expect(find.text('فحمات أمامية'), findsOneWidget);
    expect(find.text('240'), findsOneWidget);

    final widget = tester.widget<CartItemWidget>(
      find.byType(CartItemWidget),
    );

    expect(widget.item.quantity, 2);
    expect(widget.enableMutations, isTrue);
  });

  testWidgets('signed-in screen requests account cart', (tester) async {
    await pumpScreen(tester, authenticated: true);

    expect(repository.lastAuthenticated, isTrue);
  });

  testWidgets('quantity and delete actions are enabled', (tester) async {
    await pumpScreen(tester);

    final widget = tester.widget<CartItemWidget>(
      find.byType(CartItemWidget),
    );

    expect(widget.enableMutations, isTrue);
    expect(find.byIcon(Icons.delete_outline), findsWidgets);
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.byIcon(Icons.remove), findsOneWidget);
    expect(find.byTooltip('تفريغ السلة'), findsOneWidget);
  });

  testWidgets('server error offers retry', (tester) async {
    repository.fail = true;

    await pumpScreen(tester);

    expect(find.text('إعادة المحاولة'), findsOneWidget);

    repository.fail = false;

    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();

    expect(find.text('فحمات أمامية'), findsOneWidget);
  });
}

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
  int deleteCalls = 0;
  bool fail = false;

  Cart cart =  Cart(
    id: 5,
    cartId: 5,
    itemsCount: 1,
    subtotal: 240,
    items: [
      CartItem(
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

  @override
  Future<Cart> getCart({
    required bool isAuthenticated,
  }) async {
    lastAuthenticated = isAuthenticated;
    getCalls++;

    if (fail) throw StateError('Network error');

    return cart;
  }

  @override
  Future<Cart> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    return cart;
  }

  @override
  Future<Cart> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  }) async {
    deleteCalls++;

    cart =  Cart(
      id: 5,
      cartId: 5,
      itemsCount: 0,
      subtotal: 0,
      items: [],
    );

    return cart;
  }

  @override
  Future<Cart> clearCart({
    required bool isAuthenticated,
  }) async {
    return cart;
  }

  @override
  Future<Cart> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    return cart;
  }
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
          cartRepositoryProvider.overrideWith(
            (ref) => repository,
          ),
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

  testWidgets(
    'guest screen displays cart products and subtotal',
    (tester) async {
      await pumpScreen(tester);

      expect(repository.lastAuthenticated, isFalse);
      expect(find.text('فحمات أمامية'), findsOneWidget);
      expect(find.text('240'), findsOneWidget);

      final item = tester.widget<CartItemWidget>(
        find.byType(CartItemWidget),
      );

      expect(item.item.quantity, 2);
      expect(item.showDeleteActions, isFalse);
    },
  );

  testWidgets(
    'authenticated screen requests account cart',
    (tester) async {
      await pumpScreen(
        tester,
        authenticated: true,
      );

      expect(repository.lastAuthenticated, isTrue);
    },
  );

  testWidgets(
    'header displays search, edit and distinct item count',
    (tester) async {
      await pumpScreen(tester);

      expect(
        find.byTooltip('البحث عن منتجات'),
        findsOneWidget,
      );
      expect(
        find.byTooltip('تعديل السلة'),
        findsOneWidget,
      );
      expect(
        find.text('عدد المنتجات في السلة (1)'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'edit button reveals delete actions without checkboxes',
    (tester) async {
      await pumpScreen(tester);

      await tester.tap(find.byTooltip('تعديل السلة'));
      await tester.pumpAndSettle();

      expect(
        find.byTooltip('إنهاء التعديل'),
        findsOneWidget,
      );

      final itemInEditMode = tester.widget<CartItemWidget>(
        find.byType(CartItemWidget),
      );

      expect(itemInEditMode.showDeleteActions, isTrue);
      expect(find.byType(Checkbox), findsNothing);
      expect(repository.deleteCalls, 0);

      await tester.tap(find.byTooltip('إنهاء التعديل'));
      await tester.pumpAndSettle();

      final normalItem = tester.widget<CartItemWidget>(
        find.byType(CartItemWidget),
      );

      expect(normalItem.showDeleteActions, isFalse);
      expect(repository.deleteCalls, 0);
    },
  );

  testWidgets(
    'canceling delete keeps the product in cart',
    (tester) async {
      await pumpScreen(tester);

      await tester.tap(find.byTooltip('تعديل السلة'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('cart-confirm-delete')),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('هل تريد حذف هذا المنتج من السلة؟'),
        findsOneWidget,
      );
      expect(repository.deleteCalls, 0);

      await tester.tap(find.text('تراجع'));
      await tester.pumpAndSettle();

      expect(repository.deleteCalls, 0);
      expect(find.text('فحمات أمامية'), findsOneWidget);
    },
  );

  testWidgets(
    'confirming delete removes the product',
    (tester) async {
      await pumpScreen(tester);

      await tester.tap(find.byTooltip('تعديل السلة'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('cart-confirm-delete')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('حذف'));
      await tester.pumpAndSettle();

      expect(repository.deleteCalls, 1);
      expect(find.text('فحمات أمامية'), findsNothing);
    },
  );

  testWidgets(
    'server error offers retry',
    (tester) async {
      repository.fail = true;
      await pumpScreen(tester);

      expect(find.text('إعادة المحاولة'), findsOneWidget);

      repository.fail = false;

      await tester.tap(find.text('إعادة المحاولة'));
      await tester.pumpAndSettle();

      expect(find.text('فحمات أمامية'), findsOneWidget);
    },
  );
}
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/domain/entities/cart_item.dart';
import 'package:qitai/features/client/cart/domain/repositories/cart_repository.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:qitai/features/client/products/presentation/widgets/cart_product_quantity_control.dart';

class _Repository implements CartRepository {
  Cart cart = _makeCart([]);
  int addCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;

  @override
  Future<Cart> getCart({required bool isAuthenticated}) async => cart;

  @override
  Future<Cart> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    addCalls++;
    cart = _makeCart([_makeItem(productId, quantity)]);
    return cart;
  }

  @override
  Future<Cart> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    updateCalls++;
    cart = _makeCart([_makeItem(productId, quantity)]);
    return cart;
  }

  @override
  Future<Cart> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  }) async {
    deleteCalls++;
    cart = _makeCart([]);
    return cart;
  }

  @override
  Future<Cart> clearCart({required bool isAuthenticated}) async {
    cart = _makeCart([]);
    return cart;
  }
}

CartItem _makeItem(int productId, int quantity) => CartItem(
  id: productId,
  productId: productId,
  name: 'منتج',
  sku: 'SKU',
  partNumber: '123',
  quantity: quantity,
  unitPrice: 100,
  lineTotal: quantity * 100,
  imageUrl: null,
  stock: 2,
);

Cart _makeCart(List<CartItem> items) => Cart(
  id: 1,
  cartId: 1,
  itemsCount: items.length,
  subtotal: items.fold<int>(0, (sum, item) => sum + item.lineTotal),
  items: items,
);

void main() {
  late _Repository repository;

  setUp(() => repository = _Repository());

  Future<void> pumpControl(WidgetTester tester, {int stock = 2}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithValue(const Unauthenticated()),
          cartRepositoryProvider.overrideWith((ref) => repository),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Center(
              child: CartProductQuantityControl(productId: 7, stock: stock),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  testWidgets('new product shows success notice only after adding', (
    tester,
  ) async {
    await pumpControl(tester);

    await tester.tap(find.byTooltip('إضافة للسلة'));
    await tester.pumpAndSettle();

    expect(repository.addCalls, 1);
    expect(find.text('تمت الإضافة إلى السلة'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('تمت الإضافة إلى السلة'), findsNothing);

    await tester.tap(find.byTooltip('زيادة الكمية'));
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 1);
    expect(find.text('تمت الإضافة إلى السلة'), findsNothing);
  });

  testWidgets('plus at stock limit shows warning without update', (
    tester,
  ) async {
    repository.cart = _makeCart([_makeItem(7, 2)]);

    await pumpControl(tester);

    await tester.tap(find.byTooltip('زيادة الكمية'));
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 0);
    expect(
      find.text('لا يمكنك إضافة المزيد لعدم وجود كمية كافية منه.'),
      findsOneWidget,
    );
  });

  testWidgets('zero-stock add shows warning and does not call API', (
    tester,
  ) async {
    await pumpControl(tester, stock: 0);

    await tester.tap(find.byTooltip('المنتج غير متوفر'));
    await tester.pumpAndSettle();

    expect(repository.addCalls, 0);
    expect(
      find.text('لا يمكنك إضافة المزيد لعدم وجود كمية كافية منه.'),
      findsOneWidget,
    );
  });

  testWidgets('minus at one requires confirmation before deletion', (
    tester,
  ) async {
    repository.cart = _makeCart([_makeItem(7, 1)]);

    await pumpControl(tester);

    await tester.tap(find.byTooltip('إزالة من السلة'));
    await tester.pumpAndSettle();

    expect(find.text('هل تريد حذف هذا المنتج من السلة؟'), findsOneWidget);
    expect(repository.deleteCalls, 0);

    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 0);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip('إزالة من السلة'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(repository.deleteCalls, 1);
    expect(find.byTooltip('إضافة للسلة'), findsOneWidget);
  });
}

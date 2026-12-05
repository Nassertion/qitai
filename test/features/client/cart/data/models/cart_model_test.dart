
import 'package:flutter_test/flutter_test.dart';

import 'package:qitai/features/client/cart/data/models/cart_item_model.dart';
import 'package:qitai/features/client/cart/data/models/cart_model.dart';

void main() {
  const itemJson = <String, dynamic>{
    'id': 5,
    'product_id': 3,
    'name': 'فحمات أمامية (تجاري)',
    'sku': 'BRAKE-PADS-FRONT-001',
    'part_number': 'BP-F-001',
    'qty': 1,
    'unit_price': 120,
    'line_total': 120,
    'image': null,
    'stock': 25,
  };

  Map<String, dynamic> cartResponse({
    List<dynamic>? items,
    int itemsCount = 1,
    int subtotal = 120,
  }) {
    return {
      'data': {
        'id': 5,
        'cart_id': 5,
        'items_count': itemsCount,
        'subtotal': subtotal,
        'items': items ?? [itemJson],
      },
    };
  }

  group('CartItemModel', () {
    test('parses a cart item from the API', () {
      final item = CartItemModel.fromJson(itemJson);

      expect(item.id, 5);
      expect(item.productId, 3);
      expect(item.name, 'فحمات أمامية (تجاري)');
      expect(item.sku, 'BRAKE-PADS-FRONT-001');
      expect(item.partNumber, 'BP-F-001');
      expect(item.quantity, 1);
      expect(item.unitPrice, 120);
      expect(item.lineTotal, 120);
      expect(item.stock, 25);
    });

    test('supports null image', () {
      final item = CartItemModel.fromJson(itemJson);

      expect(item.imageUrl, isNull);
    });

    test('reads image URL when present', () {
      final item = CartItemModel.fromJson({
        ...itemJson,
        'image': 'https://example.com/product.png',
      });

      expect(
        item.imageUrl,
        'https://example.com/product.png',
      );
    });

    test('distinguishes cart item ID from product ID', () {
      final item = CartItemModel.fromJson(itemJson);

      expect(item.id, 5);
      expect(item.productId, 3);
      expect(item.id, isNot(item.productId));
    });

    test('throws when a required field is missing', () {
      final invalidJson = Map<String, dynamic>.from(itemJson)
        ..remove('product_id');

      expect(
        () => CartItemModel.fromJson(invalidJson),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('CartModel', () {
    test('parses the data wrapper correctly', () {
      final cart = CartModel.fromJson(cartResponse());

      expect(cart.id, 5);
      expect(cart.cartId, 5);
      expect(cart.itemsCount, 1);
      expect(cart.subtotal, 120);
      expect(cart.items, hasLength(1));
      expect(cart.items.first.productId, 3);
    });

    test('supports an empty cart', () {
      final cart = CartModel.fromJson(
        cartResponse(
          items: [],
          itemsCount: 0,
          subtotal: 0,
        ),
      );

      expect(cart.items, isEmpty);
      expect(cart.itemsCount, 0);
      expect(cart.subtotal, 0);
    });

    test('keeps the subtotal returned by the backend', () {
      final cart = CartModel.fromJson(
        cartResponse(subtotal: 100),
      );

      expect(cart.subtotal, 100);
      expect(cart.items.first.lineTotal, 120);
    });

    test('does not allow modifying items directly', () {
      final cart = CartModel.fromJson(cartResponse());

      expect(
        () => cart.items.clear(),
        throwsUnsupportedError,
      );
    });

    test('throws when the data wrapper is missing', () {
      expect(
        () => CartModel.fromJson({
          'cart_id': 5,
          'items': [],
        }),
        throwsA(isA<TypeError>()),
      );
    });
  });
}

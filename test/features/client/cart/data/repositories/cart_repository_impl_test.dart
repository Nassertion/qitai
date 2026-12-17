
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:qitai/features/client/cart/data/datasources/cart_remote_data_source.dart';
import 'package:qitai/features/client/cart/data/datasources/guest_token_storage.dart';
import 'package:qitai/features/client/cart/data/models/cart_model.dart';
import 'package:qitai/features/client/cart/data/repositories/cart_repository_impl.dart';

class FakeCartRemoteDataSource extends CartRemoteDataSource {
  FakeCartRemoteDataSource()
      : super(
          dio: Dio(),
          guestTokenStorage: GuestTokenStorage(
            SharedPreferencesAsync(),
          ),
        );

  bool? receivedAuthentication;
  int? receivedProductId;
  int? receivedQuantity;

  int? updatedCartItemId;
  int? updatedProductId;
  int? updatedQuantity;
  int? deletedCartItemId;
  bool cleared = false;
  int reloadCalls = 0;

  @override
  Future<void> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    updatedCartItemId = cartItemId;
    updatedProductId = productId;
    updatedQuantity = quantity;
    receivedAuthentication = isAuthenticated;
  }

  @override
  Future<void> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  }) async {
    deletedCartItemId = cartItemId;
    receivedAuthentication = isAuthenticated;
  }

  @override
  Future<void> clearCart({required bool isAuthenticated}) async {
    cleared = true;
    receivedAuthentication = isAuthenticated;
  }

  final CartModel model = CartModel.fromJson({
    'data': {
      'id': 5,
      'cart_id': 5,
      'items_count': 1,
      'subtotal': 120,
      'items': [
        {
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
        },
      ],
    },
  });

  @override
  Future<CartModel> getCart({
    required bool isAuthenticated,
  }) async {
    receivedAuthentication = isAuthenticated;
    reloadCalls++;
    return model;
  }

  @override
  Future<CartModel> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    receivedProductId = productId;
    receivedQuantity = quantity;
    receivedAuthentication = isAuthenticated;

    return model;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeCartRemoteDataSource dataSource;
  late CartRepositoryImpl repository;

  setUp(() {
    // Initialize an in-memory SharedPreferences platform for tests.
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    dataSource = FakeCartRemoteDataSource();
    repository = CartRepositoryImpl(dataSource);
  });

  group('CartRepositoryImpl', () {
    test('getCart maps models to domain entities', () async {
      final cart = await repository.getCart(
        isAuthenticated: false,
      );

      expect(cart.id, 5);
      expect(cart.cartId, 5);
      expect(cart.itemsCount, 1);
      expect(cart.subtotal, 120);
      expect(cart.items, hasLength(1));

      final item = cart.items.first;

      expect(item.id, 5);
      expect(item.productId, 3);
      expect(item.name, 'فحمات أمامية (تجاري)');
      expect(item.quantity, 1);
      expect(item.unitPrice, 120);
      expect(item.lineTotal, 120);
      expect(item.imageUrl, isNull);
      expect(item.stock, 25);

      expect(dataSource.receivedAuthentication, false);
    });

    test('addItem forwards arguments and maps response', () async {
      final cart = await repository.addItem(
        productId: 3,
        quantity: 1,
        isAuthenticated: true,
      );

      expect(dataSource.receivedProductId, 3);
      expect(dataSource.receivedQuantity, 1);
      expect(dataSource.receivedAuthentication, true);

      expect(cart.subtotal, 120);
      expect(cart.items.first.productId, 3);
    });

    test('update forwards item ID, product ID, and absolute quantity', () async {
      await repository.updateItem(
        cartItemId: 5,
        productId: 3,
        quantity: 4,
        isAuthenticated: true,
      );

      expect(dataSource.updatedCartItemId, 5);
      expect(dataSource.updatedProductId, 3);
      expect(dataSource.updatedQuantity, 4);
      expect(dataSource.receivedAuthentication, isTrue);
      expect(dataSource.reloadCalls, 1);
    });

    test('delete forwards item ID and refreshes cart', () async {
      await repository.deleteItem(
        cartItemId: 5,
        isAuthenticated: false,
      );

      expect(dataSource.deletedCartItemId, 5);
      expect(dataSource.reloadCalls, 1);
    });

    test('clear forwards request and refreshes cart', () async {
      await repository.clearCart(isAuthenticated: false);

      expect(dataSource.cleared, isTrue);
      expect(dataSource.reloadCalls, 1);
    });

    test('domain cart items cannot be modified', () async {
      final cart = await repository.getCart(
        isAuthenticated: false,
      );

      expect(
        () => cart.items.clear(),
        throwsUnsupportedError,
      );
    });
  });
}

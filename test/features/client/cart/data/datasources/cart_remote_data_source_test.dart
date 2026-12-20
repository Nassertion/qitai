import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:qitai/features/client/cart/data/datasources/cart_remote_data_source.dart';
import 'package:qitai/features/client/cart/data/datasources/guest_token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Dio dio;
  late CartRemoteDataSource dataSource;
  late RequestOptions lastRequest;
  late SharedPreferencesAsync preferences;

  var tokenGenerationCount = 0;

  const guestToken = '550e8400-e29b-41d4-a716-446655440000';

  final cartResponse = <String, dynamic>{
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
  };

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    preferences = SharedPreferencesAsync();
    tokenGenerationCount = 0;

    dio = Dio(BaseOptions(baseUrl: 'https://allqetayy.com/api/v1'));

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          lastRequest = options;

          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              statusCode: 200,
              data: cartResponse,
            ),
          );
        },
      ),
    );

    dataSource = CartRemoteDataSource(
      dio: dio,
      guestTokenStorage: GuestTokenStorage(
        preferences,
        tokenGenerator: () {
          tokenGenerationCount++;
          return guestToken;
        },
      ),
    );
  });

  tearDown(() {
    dio.close();
  });

  group('getCart', () {
    test('GET sends guest token for visitors', () async {
      final cart = await dataSource.getCart(isAuthenticated: false);

      expect(lastRequest.method, 'GET');
      expect(lastRequest.uri.toString(), 'https://allqetayy.com/api/v1/cart');
      expect(lastRequest.headers['X-Guest-Token'], guestToken);

      expect(tokenGenerationCount, 1);
      expect(cart.cartId, 5);
      expect(cart.itemsCount, 1);
      expect(cart.subtotal, 120);
      expect(cart.items.first.productId, 3);
    });

    test(
      'GET does not send or generate guest token for authenticated users',
      () async {
        await dataSource.getCart(isAuthenticated: true);

        expect(lastRequest.method, 'GET');
        expect(lastRequest.headers.containsKey('X-Guest-Token'), isFalse);
        expect(tokenGenerationCount, 0);
        expect(await preferences.getString('cart_guest_token'), isNull);
      },
    );
  });

  group('addItem', () {
    test('POST sends product ID, quantity and guest token', () async {
      final cart = await dataSource.addItem(
        productId: 3,
        quantity: 1,
        isAuthenticated: false,
      );

      expect(lastRequest.method, 'POST');
      expect(
        lastRequest.uri.toString(),
        'https://allqetayy.com/api/v1/cart/items',
      );
      expect(lastRequest.headers['X-Guest-Token'], guestToken);
      expect(lastRequest.data, {'product_id': 3, 'qty': 1});

      expect(cart.items.first.name, 'فحمات أمامية (تجاري)');
      expect(cart.items.first.stock, 25);
    });

    test(
      'POST does not send or generate guest token for authenticated users',
      () async {
        await dataSource.addItem(
          productId: 3,
          quantity: 1,
          isAuthenticated: true,
        );

        expect(lastRequest.headers.containsKey('X-Guest-Token'), isFalse);
        expect(tokenGenerationCount, 0);
      },
    );

    test('rejects invalid quantity before making a request', () async {
      expect(
        () => dataSource.addItem(
          productId: 3,
          quantity: 0,
          isAuthenticated: false,
        ),
        throwsArgumentError,
      );
    });

    test('rejects invalid product ID', () async {
      expect(
        () => dataSource.addItem(
          productId: 0,
          quantity: 1,
          isAuthenticated: false,
        ),
        throwsArgumentError,
      );
    });
  });

  group('cart mutations', () {
    test('PATCH uses cart item ID and absolute quantity for guests', () async {
      await dataSource.updateItem(
        cartItemId: 7,
        productId: 3,
        quantity: 4,
        isAuthenticated: false,
      );

      expect(lastRequest.method, 'PATCH');
      expect(lastRequest.path, '/cart/items/7');
      expect(lastRequest.data, {'product_id': 3, 'qty': 4});
      expect(lastRequest.headers['X-Guest-Token'], guestToken);
    });

    test('PATCH does not create guest token for signed-in users', () async {
      await dataSource.updateItem(
        cartItemId: 7,
        productId: 3,
        quantity: 4,
        isAuthenticated: true,
      );

      expect(lastRequest.method, 'PATCH');
      expect(lastRequest.headers.containsKey('X-Guest-Token'), isFalse);
      expect(tokenGenerationCount, 0);
    });

    test('DELETE removes a single item by cart item ID', () async {
      await dataSource.deleteItem(cartItemId: 7, isAuthenticated: false);

      expect(lastRequest.method, 'DELETE');
      expect(lastRequest.path, '/cart/items/7');
      expect(lastRequest.headers['X-Guest-Token'], guestToken);
    });

    test(
      'DELETE clear uses authenticated session without guest token',
      () async {
        await dataSource.clearCart(isAuthenticated: true);

        expect(lastRequest.method, 'DELETE');
        expect(lastRequest.path, '/cart/clear');
        expect(lastRequest.headers.containsKey('X-Guest-Token'), isFalse);
        expect(tokenGenerationCount, 0);
      },
    );

    test('PATCH rejects invalid quantity before network request', () async {
      expect(
        () => dataSource.updateItem(
          cartItemId: 7,
          productId: 3,
          quantity: 0,
          isAuthenticated: false,
        ),
        throwsArgumentError,
      );
    });
  });
}

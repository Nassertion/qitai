
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:qitai/core/network/dio_provider.dart';
import 'package:qitai/features/client/cart/data/datasources/guest_token_storage.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const guestToken = '550e8400-e29b-41d4-a716-446655440000';

  late Dio dio;
  late ProviderContainer container;
  late RequestOptions lastRequest;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    dio = Dio(
      BaseOptions(
        baseUrl: 'https://allqetayy.com/api/v1',
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          lastRequest = options;

          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              statusCode: 200,
              data: {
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
              },
            ),
          );
        },
      ),
    );

    container = ProviderContainer(
      overrides: [
        dioProvider.overrideWith((ref) => dio),
        guestTokenStorageProvider.overrideWith(
          (ref) => GuestTokenStorage(
            SharedPreferencesAsync(),
            tokenGenerator: () => guestToken,
          ),
        ),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    dio.close(force: true);
  });

  group('CartRepositoryProvider', () {
    test('fetches guest cart using the app Dio', () async {
      final repository = container.read(
        cartRepositoryProvider,
      );

      final cart = await repository.getCart(
        isAuthenticated: false,
      );

      expect(lastRequest.method, 'GET');
      expect(lastRequest.path, '/cart');
      expect(
        lastRequest.headers['X-Guest-Token'],
        guestToken,
      );

      expect(cart.cartId, 5);
      expect(cart.itemsCount, 1);
      expect(cart.subtotal, 120);
      expect(cart.items.first.productId, 3);
    });

    test('adds an item using the guest token', () async {
      final repository = container.read(
        cartRepositoryProvider,
      );

      final cart = await repository.addItem(
        productId: 3,
        quantity: 1,
        isAuthenticated: false,
      );

      expect(lastRequest.method, 'POST');
      expect(lastRequest.path, '/cart/items');

      expect(
        lastRequest.data,
        {
          'product_id': 3,
          'qty': 1,
        },
      );

      expect(
        lastRequest.headers['X-Guest-Token'],
        guestToken,
      );

      expect(cart.items.first.productId, 3);
    });

    test('does not attach guest token when authenticated', () async {
      final repository = container.read(
        cartRepositoryProvider,
      );

      await repository.getCart(
        isAuthenticated: true,
      );

      expect(
        lastRequest.headers.containsKey('X-Guest-Token'),
        isFalse,
      );
    });
  });
}


import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:qitai/features/client/auth/data/datasources/auth_remote_data_source_impl.dart';
import 'package:qitai/features/client/cart/data/datasources/guest_token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const guestToken = '550e8400-e29b-41d4-a716-446655440000';

  late Dio dio;
  late AuthRemoteDataSourceImpl dataSource;
  late List<RequestOptions> requests;
  late int tokenGenerationCount;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    requests = [];
    tokenGenerationCount = 0;

    dio = Dio(
      BaseOptions(
        baseUrl: 'https://allqetayy.com/api/v1',
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);

          if (options.path == '/auth/verify-otp') {
            handler.resolve(
              Response<Map<String, dynamic>>(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'token': 'test-access-token',
                  'user': {
                    'id': 2,
                    'phone': '0552222222',
                    'role': 'user',
                    'is_active': true,
                    'name': 'Test User',
                    'email': null,
                    'created_at': null,
                    'updated_at': null,
                  },
                },
              ),
            );
            return;
          }

          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              statusCode: 200,
              data: {},
            ),
          );
        },
      ),
    );

    final guestTokenStorage = GuestTokenStorage(
      SharedPreferencesAsync(),
      tokenGenerator: () {
        tokenGenerationCount++;
        return guestToken;
      },
    );

    dataSource = AuthRemoteDataSourceImpl(
      dio,
      guestTokenStorage: guestTokenStorage,
    );
  });

  tearDown(() {
    dio.close(force: true);
  });

  group('AuthRemoteDataSourceImpl', () {
    test('sendOtp sends guest token in headers', () async {
      await dataSource.sendOtp('0552222222');

      expect(requests, hasLength(1));

      final request = requests.single;

      expect(request.method, 'POST');
      expect(request.path, '/auth/send-otp');

      expect(
        request.headers['X-Guest-Token'],
        guestToken,
      );

      expect(
        request.data,
        {'phone': '0552222222'},
      );

      expect(tokenGenerationCount, 1);
    });

    test('verifyOtp sends guest token in headers', () async {
      final session = await dataSource.verifyOtp(
        phone: '0552222222',
        code: '123456',
      );

      expect(requests, hasLength(1));

      final request = requests.single;

      expect(request.method, 'POST');
      expect(request.path, '/auth/verify-otp');

      expect(
        request.headers['X-Guest-Token'],
        guestToken,
      );

      expect(
        request.data,
        {
          'phone': '0552222222',
          'code': '123456',
        },
      );

      expect(session.accessToken, 'test-access-token');
      expect(session.user.id, 2);
    });

    test('sendOtp and verifyOtp reuse the same guest token', () async {
      await dataSource.sendOtp('0552222222');

      await dataSource.verifyOtp(
        phone: '0552222222',
        code: '123456',
      );

      expect(requests, hasLength(2));

      expect(requests[0].path, '/auth/send-otp');
      expect(requests[1].path, '/auth/verify-otp');

      expect(
        requests[0].headers['X-Guest-Token'],
        guestToken,
      );

      expect(
        requests[1].headers['X-Guest-Token'],
        guestToken,
      );

      expect(tokenGenerationCount, 1);
    });

    test('verifyOtp reuses existing guest token', () async {
      await dataSource.verifyOtp(
        phone: '0552222222',
        code: '123456',
      );

      await dataSource.verifyOtp(
        phone: '0552222222',
        code: '654321',
      );

      expect(requests, hasLength(2));

      expect(
        requests[0].headers['X-Guest-Token'],
        guestToken,
      );

      expect(
        requests[1].headers['X-Guest-Token'],
        guestToken,
      );

      expect(tokenGenerationCount, 1);
    });

    test('sendOtp uses a previously stored token', () async {
      await SharedPreferencesAsync().setString(
        'cart_guest_token',
        'previously-stored-token',
      );

      await dataSource.sendOtp('0552222222');

      expect(
        requests.single.headers['X-Guest-Token'],
        'previously-stored-token',
      );

      expect(tokenGenerationCount, 0);
    });

    test('verifyOtp uses a previously stored token', () async {
      await SharedPreferencesAsync().setString(
        'cart_guest_token',
        'previously-stored-token',
      );

      await dataSource.verifyOtp(
        phone: '0552222222',
        code: '123456',
      );

      expect(
        requests.single.headers['X-Guest-Token'],
        'previously-stored-token',
      );

      expect(tokenGenerationCount, 0);
    });
  });
}

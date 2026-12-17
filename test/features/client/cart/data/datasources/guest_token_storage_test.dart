import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:qitai/features/client/cart/data/datasources/guest_token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferencesAsync preferences;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    preferences = SharedPreferencesAsync();
  });

  group('GuestTokenStorage', () {
    test('generates and stores a token on first use', () async {
      final storage = GuestTokenStorage(
        preferences,
        tokenGenerator: () => 'test-guest-token',
      );

      final token = await storage.getOrCreateToken();

      expect(token, 'test-guest-token');
      expect(
        await preferences.getString('cart_guest_token'),
        'test-guest-token',
      );
    });

    test('reuses existing token', () async {
      await preferences.setString('cart_guest_token', 'existing-token');

      var generatorCalls = 0;

      final storage = GuestTokenStorage(
        preferences,
        tokenGenerator: () {
          generatorCalls++;
          return 'new-token';
        },
      );

      final token = await storage.getOrCreateToken();

      expect(token, 'existing-token');
      expect(generatorCalls, 0);
    });

    test('keeps the same token across instances', () async {
      final firstStorage = GuestTokenStorage(
        preferences,
        tokenGenerator: () => 'persistent-token',
      );

      await firstStorage.getOrCreateToken();

      final secondStorage = GuestTokenStorage(
        SharedPreferencesAsync(),
        tokenGenerator: () => 'different-token',
      );

      expect(await secondStorage.getOrCreateToken(), 'persistent-token');
    });

    test('creates only one token for concurrent requests', () async {
      var generatorCalls = 0;

      final storage = GuestTokenStorage(
        preferences,
        tokenGenerator: () {
          generatorCalls++;
          return 'single-token';
        },
      );

      final tokens = await Future.wait([
        storage.getOrCreateToken(),
        storage.getOrCreateToken(),
        storage.getOrCreateToken(),
      ]);

      expect(tokens, everyElement('single-token'));
      expect(generatorCalls, 1);
    });

    test('generates a valid UUID v4 by default', () async {
      final storage = GuestTokenStorage(preferences);

      final token = await storage.getOrCreateToken();

      final uuidV4Pattern = RegExp(
        r'^[0-9a-f]{8}-'
        r'[0-9a-f]{4}-'
        r'4[0-9a-f]{3}-'
        r'[89ab][0-9a-f]{3}-'
        r'[0-9a-f]{12}$',
      );

      expect(uuidV4Pattern.hasMatch(token), isTrue);
    });

    test('clear removes token without generating a replacement', () async {
      var generation = 0;

      final storage = GuestTokenStorage(
        preferences,
        tokenGenerator: () => 'token-${++generation}',
      );

      expect(await storage.getOrCreateToken(), 'token-1');

      await storage.clearToken();

      expect(await preferences.getString('cart_guest_token'), isNull);
      expect(generation, 1);

      expect(await storage.getOrCreateToken(), 'token-2');
      expect(generation, 2);

      expect(await preferences.getString('cart_guest_token'), 'token-2');
    });

    test('clear waits for an in-flight token creation', () async {
      var generation = 0;

      final storage = GuestTokenStorage(
        preferences,
        tokenGenerator: () => 'token-${++generation}',
      );

      final firstToken = storage.getOrCreateToken();
      final clearing = storage.clearToken();

      expect(await firstToken, 'token-1');

      await clearing;

      expect(await preferences.getString('cart_guest_token'), isNull);

      expect(await storage.getOrCreateToken(), 'token-2');
    });
  });
}

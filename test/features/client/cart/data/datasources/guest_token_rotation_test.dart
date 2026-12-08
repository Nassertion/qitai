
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

  test('rotation replaces the stored guest token', () async {
    var generation = 0;

    final storage = GuestTokenStorage(
      preferences,
      tokenGenerator: () => 'token-${++generation}',
    );

    expect(await storage.getOrCreateToken(), 'token-1');
    expect(await storage.rotateToken(), 'token-2');
    expect(await storage.getOrCreateToken(), 'token-2');

    expect(
      await preferences.getString('cart_guest_token'),
      'token-2',
    );
  });

  test('new instance reads the rotated token', () async {
    var generation = 0;

    final firstStorage = GuestTokenStorage(
      preferences,
      tokenGenerator: () => 'token-${++generation}',
    );

    await firstStorage.getOrCreateToken();
    await firstStorage.rotateToken();

    final secondStorage = GuestTokenStorage(
      SharedPreferencesAsync(),
      tokenGenerator: () => 'unexpected-token',
    );

    expect(
      await secondStorage.getOrCreateToken(),
      'token-2',
    );
  });

  test('rotation waits for initial token creation', () async {
    var generation = 0;

    final storage = GuestTokenStorage(
      preferences,
      tokenGenerator: () => 'token-${++generation}',
    );

    final initialToken = storage.getOrCreateToken();
    final rotatedToken = storage.rotateToken();

    expect(await initialToken, 'token-1');
    expect(await rotatedToken, 'token-2');
    expect(await storage.getOrCreateToken(), 'token-2');
  });

  test('concurrent rotations are serialized', () async {
    var generation = 0;

    final storage = GuestTokenStorage(
      preferences,
      tokenGenerator: () => 'token-${++generation}',
    );

    await storage.getOrCreateToken();

    final results = await Future.wait([
      storage.rotateToken(),
      storage.rotateToken(),
    ]);

    expect(results, ['token-2', 'token-3']);
    expect(await storage.getOrCreateToken(), 'token-3');
    expect(
      await preferences.getString('cart_guest_token'),
      'token-3',
    );
  });
}


import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:qitai/features/client/auth/domain/entities/auth_session.dart';
import 'package:qitai/features/client/auth/domain/repositories/auth_repository.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_provider.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/data/datasources/guest_token_storage.dart';
import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/domain/entities/cart_item.dart';
import 'package:qitai/features/client/cart/domain/repositories/cart_repository.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:qitai/features/client/cart/presentation/providers/remote_cart_notifier.dart';
import 'package:qitai/features/client/user/account/domain/entities/user.dart';
import 'package:qitai/features/client/user/account/presentation/providers/current_user_notifier.dart';

class FakeSessionAuthRepository implements AuthRepository {
  User activeUser;
  bool loggedIn = false;

  FakeSessionAuthRepository(this.activeUser);

  @override
  Future<AuthSession> verifyOtp({
    required String phone,
    required String code,
  }) async {
    loggedIn = true;

    return AuthSession(
      accessToken: 'test-token',
      user: activeUser,
    );
  }

  @override
  Future<void> sendOtp(String phone) async {}

  @override
  Future<User> getCurrentUser() async => activeUser;

  @override
  Future<bool> isAuthenticated() async => loggedIn;

  @override
  Future<void> logout() async {
    loggedIn = false;
  }

  @override
  Future<void> clearSession() async {
    loggedIn = false;
  }
}

class FakeSessionCartRepository implements CartRepository {
  int getCalls = 0;
  int activeAccountId = 0;

  @override
  Future<Cart> getCart({
    required bool isAuthenticated,
  }) async {
    getCalls++;

    final accountId = isAuthenticated ? activeAccountId : 0;

    return Cart(
      id: accountId,
      cartId: accountId,
      itemsCount: accountId == 0 ? 0 : 1,
      subtotal: accountId == 0 ? 0 : 120,
      items: accountId == 0
          ? []
          : [
              CartItem(
                id: accountId,
                productId: accountId,
                name: 'Product for account $accountId',
                sku: 'SKU-$accountId',
                partNumber: 'PART-$accountId',
                quantity: 1,
                unitPrice: 120,
                lineTotal: 120,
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
  Future<Cart> clearCart({
    required bool isAuthenticated,
  }) async => getCart(isAuthenticated: isAuthenticated);

  @override
  Future<Cart> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) {
    return getCart(isAuthenticated: isAuthenticated);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  User createUser(int id) {
    return User(
      id: id,
      phone: '0552222222',
      role: 'user',
      name: 'User $id',
    );
  }

  late GuestTokenStorage guestTokenStorage;
  late SharedPreferencesAsync preferences;
  late FakeSessionAuthRepository authRepository;
  late FakeSessionCartRepository cartRepository;
  late ProviderContainer container;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    preferences = SharedPreferencesAsync();

    var tokenSequence = 0;

    guestTokenStorage = GuestTokenStorage(
      preferences,
      tokenGenerator: () => 'test-guest-${++tokenSequence}',
    );

    authRepository = FakeSessionAuthRepository(createUser(1));
    cartRepository = FakeSessionCartRepository();

    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(authRepository),
        cartRepositoryProvider.overrideWith(
          (ref) => cartRepository,
        ),
        guestTokenStorageProvider.overrideWith(
          (ref) => guestTokenStorage,
        ),
      ],
    );
  });

  tearDown(() {
    container.dispose();
  });

  test('login refreshes the authenticated cart', () async {
    expect(
      await guestTokenStorage.getOrCreateToken(),
      'test-guest-1',
    );

    cartRepository.activeAccountId = 1;

    final subscription = container.listen(
      remoteCartProvider(true),
      (_, _) {},
    );
    addTearDown(subscription.close);

    await container.read(remoteCartProvider(true).future);
    expect(cartRepository.getCalls, 1);

    await container.read(authProvider.notifier).verifyOtp(
      phone: '0552222222',
      code: '123456',
    );

    final cart = await container.read(remoteCartProvider(true).future);

    expect(cart.items.first.productId, 1);
    expect(cartRepository.getCalls, 2);
    expect(container.read(authProvider), isA<Authenticated>());

    expect(
      await preferences.getString('cart_guest_token'),
      isNull,
    );
  });

  test('switching accounts does not reuse old cart', () async {
    final subscription = container.listen(
      remoteCartProvider(true),
      (_, _) {},
    );
    addTearDown(subscription.close);

    cartRepository.activeAccountId = 1;

    await container.read(authProvider.notifier).verifyOtp(
      phone: '0552222222',
      code: '123456',
    );

    final firstCart = await container.read(
      remoteCartProvider(true).future,
    );

    expect(firstCart.items.first.productId, 1);

    await container.read(authProvider.notifier).logout();

    authRepository.activeUser = createUser(2);
    cartRepository.activeAccountId = 2;

    await container.read(authProvider.notifier).verifyOtp(
      phone: '0552222222',
      code: '654321',
    );

    final secondCart = await container.read(
      remoteCartProvider(true).future,
    );

    expect(secondCart.items.first.productId, 2);
    expect(container.read(currentUserProvider)?.id, 2);
  });

  test('logout clears user and refreshes guest cart', () async {
    final guestSubscription = container.listen(
      remoteCartProvider(false),
      (_, _) {},
    );
    addTearDown(guestSubscription.close);

    final guestBefore = await container.read(
      remoteCartProvider(false).future,
    );

    expect(guestBefore.items, isEmpty);
    final callsBefore = cartRepository.getCalls;

    await container.read(authProvider.notifier).verifyOtp(
      phone: '0552222222',
      code: '123456',
    );

    await container.read(authProvider.notifier).logout();

    final guestAfter = await container.read(
      remoteCartProvider(false).future,
    );

    expect(guestAfter.items, isEmpty);
    expect(
      cartRepository.getCalls,
      greaterThan(callsBefore),
    );
    expect(container.read(authProvider), isA<Unauthenticated>());
    expect(container.read(currentUserProvider), isNull);
  });
}

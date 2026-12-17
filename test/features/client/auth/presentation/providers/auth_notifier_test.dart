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
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:qitai/features/client/user/account/domain/entities/user.dart';
import 'package:qitai/features/client/user/account/presentation/providers/current_user_notifier.dart';

class FakeAuthRepository implements AuthRepository {
  final AuthSession session;
  bool logoutCalled = false;

  FakeAuthRepository({required this.session});

  @override
  Future<void> sendOtp(String phone) async {}

  @override
  Future<AuthSession> verifyOtp({
    required String phone,
    required String code,
  }) async {
    return session;
  }

  @override
  Future<User> getCurrentUser() async {
    return session.user;
  }

  @override
  Future<void> logout() async {
    logoutCalled = true;
  }

  @override
  Future<void> clearSession() async {}

  @override
  Future<bool> isAuthenticated() async {
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferencesAsync preferences;
  late GuestTokenStorage guestTokenStorage;
  late int tokenGenerationCount;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();

    preferences = SharedPreferencesAsync();
    tokenGenerationCount = 0;

    guestTokenStorage = GuestTokenStorage(
      preferences,
      tokenGenerator: () => 'test-guest-${++tokenGenerationCount}',
    );
  });

  final user = User(
    id: 2,
    phone: '0552222222',
    role: 'user',
    name: 'User 8MGJ',
  );

  final session = AuthSession(accessToken: 'test_token', user: user);

  ProviderContainer createContainer(FakeAuthRepository repository) {
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(repository),
        guestTokenStorageProvider.overrideWith((ref) => guestTokenStorage),
      ],
    );

    addTearDown(container.dispose);

    return container;
  }

  test('verifyOtp should set current user and authenticate', () async {
    final repository = FakeAuthRepository(session: session);
    final container = createContainer(repository);

    expect(await guestTokenStorage.getOrCreateToken(), 'test-guest-1');

    final notifier = container.read(authProvider.notifier);

    await notifier.verifyOtp(phone: '0552222222', code: '532275');

    expect(notifier.state, isA<Authenticated>());

    expect(await preferences.getString('cart_guest_token'), isNull);
    expect(tokenGenerationCount, 1);

    final currentUser = container.read(currentUserProvider);

    expect(currentUser, isNotNull);
    expect(currentUser?.id, 2);
    expect(currentUser?.phone, '0552222222');
    expect(currentUser?.name, 'User 8MGJ');
  });

  test('logout clears guest token and creates a new one lazily', () async {
    final repository = FakeAuthRepository(session: session);
    final container = createContainer(repository);

    expect(await guestTokenStorage.getOrCreateToken(), 'test-guest-1');

    final notifier = container.read(authProvider.notifier);

    container.read(currentUserProvider.notifier).setUser(user);
    notifier.state = const Authenticated();

    await notifier.logout();

    expect(repository.logoutCalled, isTrue);
    expect(notifier.state, isA<Unauthenticated>());
    expect(container.read(currentUserProvider), isNull);

    expect(await preferences.getString('cart_guest_token'), isNull);
    expect(tokenGenerationCount, 1);

    expect(await guestTokenStorage.getOrCreateToken(), 'test-guest-2');
    expect(tokenGenerationCount, 2);
  });

  test('initialize should load current user when authenticated', () async {
    final repository = FakeAuthRepository(session: session);
    final container = createContainer(repository);

    final notifier = container.read(authProvider.notifier);

    await notifier.initialize();

    expect(notifier.state, isA<Authenticated>());

    final currentUser = container.read(currentUserProvider);

    expect(currentUser, isNotNull);
    expect(currentUser?.id, 2);
    expect(currentUser?.phone, '0552222222');
    expect(currentUser?.name, 'User 8MGJ');
  });
}

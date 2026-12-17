import 'dart:async';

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

class FakeAuthRepository implements AuthRepository {
  final authCheck = Completer<bool>();

  int logoutCalls = 0;
  int getCurrentUserCalls = 0;

  @override
  Future<bool> isAuthenticated() {
    return authCheck.future;
  }

  @override
  Future<void> logout() async {
    logoutCalls++;
  }

  @override
  Future<void> clearSession() async {}

  @override
  Future<User> getCurrentUser() async {
    getCurrentUserCalls++;
    throw Exception('Unable to fetch current user');
  }

  @override
  Future<void> sendOtp(String phone) async {
    throw UnimplementedError();
  }

  @override
  Future<AuthSession> verifyOtp({
    required String phone,
    required String code,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('Old initialize must not authenticate after logout', () async {
    final repository = FakeAuthRepository();

    final guestTokenStorage = GuestTokenStorage(
      SharedPreferencesAsync(),
      tokenGenerator: () => 'test-guest-token',
    );

    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWith((ref) => repository),
        guestTokenStorageProvider.overrideWith((ref) => guestTokenStorage),
      ],
    );

    addTearDown(container.dispose);

    final subscription = container.listen(authProvider, (_, _) {});
    addTearDown(subscription.close);

    final notifier = container.read(authProvider.notifier);

    final initializeFuture = notifier.initialize();

    expect(container.read(authProvider), isA<AuthInitial>());

    await notifier.logout();

    expect(repository.logoutCalls, 1);
    expect(container.read(authProvider), isA<Unauthenticated>());

    repository.authCheck.complete(true);

    await initializeFuture;

    expect(
      container.read(authProvider),
      isA<Unauthenticated>(),
      reason:
          'A stale initialization response must not '
          'restore authentication after logout.',
    );
  });
}

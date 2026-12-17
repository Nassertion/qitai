import 'package:flutter/foundation.dart';
import 'package:qitai/core/errors/app_exception.dart';
import 'package:qitai/core/network/auth_session_events.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:qitai/features/client/cart/presentation/providers/remote_cart_notifier.dart';
import 'package:qitai/features/client/user/account/presentation/providers/current_user_notifier.dart';
import 'package:qitai/features/client/user/cars/presentation/providers/user_car_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'auth_provider.dart';
import 'auth_state.dart';

part 'auth_notifier.g.dart';

@Riverpod(keepAlive: true)
class Auth extends _$Auth {
  int _sessionVersion = 0;

  @override
  AuthState build() {
    final sessionEvents = ref.read(authSessionEventsProvider);

    sessionEvents.registerSessionExpiredHandler(_handleUnauthorized);

    ref.onDispose(sessionEvents.unregisterSessionExpiredHandler);

    return const AuthInitial();
  }

  int _newSessionOperation() {
    return ++_sessionVersion;
  }

  bool _isCurrentSessionOperation(int version) {
    return ref.mounted && version == _sessionVersion;
  }

  void _clearUserCarsCache() {
    ref.invalidate(userCarsProvider);
  }

  void _invalidateCartCache() {
    ref.invalidate(remoteCartProvider(false));
    ref.invalidate(remoteCartProvider(true));
  }

  Future<void> _clearGuestToken() async {
    try {
      await ref.read(guestTokenStorageProvider).clearToken();
    } catch (error, stackTrace) {
      if (kDebugMode) {
        debugPrint('Failed to clear guest token: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
      rethrow;
    }
  }

  Future<void> initialize() async {
    final version = _newSessionOperation();
    final repository = ref.read(authRepositoryProvider);

    final isAuthenticated = await repository.isAuthenticated();

    if (!_isCurrentSessionOperation(version)) return;

    if (!isAuthenticated) {
      ref.read(currentUserProvider.notifier).clearUser();
      _clearUserCarsCache();

      state = const Unauthenticated();
      _invalidateCartCache();
      return;
    }

    try {
      final user = await ref.read(getCurrentUserProvider)();

      if (!_isCurrentSessionOperation(version)) return;

      ref.read(currentUserProvider.notifier).setUser(user);
      _clearUserCarsCache();

      state = const Authenticated();
      _invalidateCartCache();
    } on AppException catch (e) {
      if (!_isCurrentSessionOperation(version)) return;

      if (e.statusCode == 401) {
        await repository.clearSession();

        if (!_isCurrentSessionOperation(version)) return;

        try {
          await _clearGuestToken();
        } finally {
          if (_isCurrentSessionOperation(version)) {
            ref.read(currentUserProvider.notifier).clearUser();
            _clearUserCarsCache();

            state = const Unauthenticated();
            _invalidateCartCache();
          }
        }
        return;
      }

      _clearUserCarsCache();
      state = const Authenticated();
      _invalidateCartCache();
    } catch (_) {
      if (!_isCurrentSessionOperation(version)) return;

      _clearUserCarsCache();
      state = const Authenticated();
      _invalidateCartCache();
    }
  }

  Future<void> _handleUnauthorized() async {
    final version = _newSessionOperation();

    try {
      await ref.read(authRepositoryProvider).clearSession();
    } finally {
      if (_isCurrentSessionOperation(version)) {
        try {
          await _clearGuestToken();
        } finally {
          if (_isCurrentSessionOperation(version)) {
            ref.read(currentUserProvider.notifier).clearUser();
            _clearUserCarsCache();

            state = const Unauthenticated();
            _invalidateCartCache();
          }
        }
      }
    }
  }

  Future<void> sendOtp(String phone) {
    return ref.read(sendOtpProvider)(phone);
  }

  Future<void> verifyOtp({required String phone, required String code}) async {
    final version = _newSessionOperation();

    final session = await ref.read(verifyOtpProvider)(phone: phone, code: code);

    if (!_isCurrentSessionOperation(version)) return;

    // The backend has merged the guest cart during OTP verification.
    try {
      await _clearGuestToken();
    } finally {
      if (_isCurrentSessionOperation(version)) {
        ref.read(currentUserProvider.notifier).setUser(session.user);

        _clearUserCarsCache();

        state = const Authenticated();
        _invalidateCartCache();
      }
    }
  }

  Future<void> logout() async {
    final version = _newSessionOperation();

    try {
      await ref.read(logoutProvider)();
    } finally {
      if (_isCurrentSessionOperation(version)) {
        try {
          await _clearGuestToken();
        } finally {
          if (_isCurrentSessionOperation(version)) {
            ref.read(currentUserProvider.notifier).clearUser();
            _clearUserCarsCache();

            state = const Unauthenticated();
            _invalidateCartCache();
          }
        }
      }
    }
  }
}

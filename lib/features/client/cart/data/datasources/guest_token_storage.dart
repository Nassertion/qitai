import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

class GuestTokenStorage {
  GuestTokenStorage(this._preferences, {String Function()? tokenGenerator})
    : _tokenGenerator = tokenGenerator ?? _generateUuidV4;

  static const String _storageKey = 'cart_guest_token';

  final SharedPreferencesAsync _preferences;
  final String Function() _tokenGenerator;

  Future<String>? _tokenFuture;
  Future<void>? _pendingClear;

  Future<String> getOrCreateToken() {
    final pendingClear = _pendingClear;

    if (pendingClear != null) {
      return pendingClear.then((_) => getOrCreateToken());
    }

    return _tokenFuture ??= _loadOrCreate();
  }

  Future<String> _loadOrCreate() async {
    try {
      final existingToken = await _preferences.getString(_storageKey);

      if (existingToken != null && existingToken.isNotEmpty) {
        return existingToken;
      }

      final newToken = _generateToken();

      await _preferences.setString(_storageKey, newToken);

      return newToken;
    } catch (_) {
      _tokenFuture = null;
      rethrow;
    }
  }

  Future<void> clearToken() {
    final previousClear = _pendingClear;
    final previousToken = _tokenFuture;

    final operation = _clearAfter(previousClear, previousToken);

    _pendingClear = operation;
    _tokenFuture = null;

    operation.then(
      (_) {
        if (identical(_pendingClear, operation)) {
          _pendingClear = null;
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (identical(_pendingClear, operation)) {
          _pendingClear = null;
        }
      },
    );

    return operation;
  }

  Future<void> _clearAfter(
    Future<void>? previousClear,
    Future<String>? previousToken,
  ) async {
    if (previousClear != null) {
      try {
        await previousClear;
      } catch (_) {
        // Allow a later clear to retry.
      }
    }

    if (previousToken != null) {
      try {
        await previousToken;
      } catch (_) {
        // Clearing must still proceed after a failed read.
      }
    }

    await _preferences.remove(_storageKey);
  }

  Future<String> rotateToken() {
    final previousOperation = _tokenFuture;

    final operation = _rotateAfter(previousOperation);
    _tokenFuture = operation;

    return operation;
  }

  Future<String> _rotateAfter(Future<String>? previousOperation) async {
    try {
      if (previousOperation != null) {
        try {
          await previousOperation;
        } catch (_) {
          // Retry even if a previous read failed.
        }
      }

      final newToken = _generateToken();

      await _preferences.setString(_storageKey, newToken);

      return newToken;
    } catch (_) {
      _tokenFuture = null;
      rethrow;
    }
  }

  String _generateToken() {
    final token = _tokenGenerator();

    if (token.isEmpty) {
      throw StateError('Guest token cannot be empty.');
    }

    return token;
  }

  static String _generateUuidV4() {
    final random = Random.secure();

    final bytes = List<int>.generate(16, (_) => random.nextInt(256));

    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    final hex = bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();

    return '${hex.substring(0, 8)}-'
        '${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-'
        '${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
  }
}

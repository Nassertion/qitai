
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

class GuestTokenStorage {
  GuestTokenStorage(
    this._preferences, {
    String Function()? tokenGenerator,
  }) : _tokenGenerator = tokenGenerator ?? _generateUuidV4;

  static const String _storageKey = 'cart_guest_token';

  final SharedPreferencesAsync _preferences;
  final String Function() _tokenGenerator;

  Future<String>? _tokenFuture;

  Future<String> getOrCreateToken() {
    return _tokenFuture ??= _loadOrCreate();
  }

  Future<String> _loadOrCreate() async {
    try {
      final existingToken = await _preferences.getString(_storageKey);

      if (existingToken != null && existingToken.isNotEmpty) {
        return existingToken;
      }

      final newToken = _tokenGenerator();

      if (newToken.isEmpty) {
        throw StateError('Guest token cannot be empty.');
      }

      await _preferences.setString(_storageKey, newToken);

      return newToken;
    } catch (_) {
      // Allow a later request to retry if storage fails.
      _tokenFuture = null;
      rethrow;
    }
  }

  static String _generateUuidV4() {
    final random = Random.secure();

    final bytes = List<int>.generate(
      16,
      (_) => random.nextInt(256),
    );

    // UUID version 4.
    bytes[6] = (bytes[6] & 0x0f) | 0x40;

    // RFC 4122 UUID variant.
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

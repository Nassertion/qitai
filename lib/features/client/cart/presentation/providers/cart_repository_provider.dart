
import 'package:qitai/core/network/dio_provider.dart';
import 'package:qitai/features/client/cart/data/datasources/cart_remote_data_source.dart';
import 'package:qitai/features/client/cart/data/datasources/guest_token_storage.dart';
import 'package:qitai/features/client/cart/data/repositories/cart_repository_impl.dart';
import 'package:qitai/features/client/cart/domain/repositories/cart_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'cart_repository_provider.g.dart';

@Riverpod(keepAlive: true)
GuestTokenStorage guestTokenStorage(Ref ref) {
  return GuestTokenStorage(
    SharedPreferencesAsync(),
  );
}

@Riverpod(keepAlive: true)
CartRemoteDataSource cartRemoteDataSource(Ref ref) {
  final dio = ref.watch(dioProvider);
  final guestTokenStorage = ref.watch(guestTokenStorageProvider);

  return CartRemoteDataSource(
    dio: dio,
    guestTokenStorage: guestTokenStorage,
  );
}

@Riverpod(keepAlive: true)
CartRepository cartRepository(Ref ref) {
  final remoteDataSource = ref.watch(
    cartRemoteDataSourceProvider,
  );

  return CartRepositoryImpl(remoteDataSource);
}

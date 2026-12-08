// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'remote_cart_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(RemoteCart)
final remoteCartProvider = RemoteCartFamily._();

final class RemoteCartProvider
    extends $AsyncNotifierProvider<RemoteCart, Cart> {
  RemoteCartProvider._({
    required RemoteCartFamily super.from,
    required bool super.argument,
  }) : super(
         retry: null,
         name: r'remoteCartProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$remoteCartHash();

  @override
  String toString() {
    return r'remoteCartProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  RemoteCart create() => RemoteCart();

  @override
  bool operator ==(Object other) {
    return other is RemoteCartProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$remoteCartHash() => r'2d48380970a6a51b409490975659f52560d82602';

final class RemoteCartFamily extends $Family
    with
        $ClassFamilyOverride<
          RemoteCart,
          AsyncValue<Cart>,
          Cart,
          FutureOr<Cart>,
          bool
        > {
  RemoteCartFamily._()
    : super(
        retry: null,
        name: r'remoteCartProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  RemoteCartProvider call(bool isAuthenticated) =>
      RemoteCartProvider._(argument: isAuthenticated, from: this);

  @override
  String toString() => r'remoteCartProvider';
}

abstract class _$RemoteCart extends $AsyncNotifier<Cart> {
  late final _$args = ref.$arg as bool;
  bool get isAuthenticated => _$args;

  FutureOr<Cart> build(bool isAuthenticated);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<Cart>, Cart>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<Cart>, Cart>,
              AsyncValue<Cart>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

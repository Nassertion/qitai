
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/presentation/providers/remote_cart_notifier.dart';

/// Displays the number of distinct products in the cart.
/// All screens read from the same remote cart state.
class CartQuantityBadge extends ConsumerWidget {
  const CartQuantityBadge({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final isAuthenticated = auth is Authenticated;

    final cart = auth is AuthInitial
        ? null
        : ref.watch(
            remoteCartProvider(isAuthenticated),
          ).asData?.value;

    // Count distinct products, not total quantities.
    final count = cart?.items.length ?? 0;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        child,
        if (count > 0)
          Positioned(
            top: -5,
            right: -7,
            child: Container(
              constraints: const BoxConstraints(
                minWidth: 17,
                minHeight: 17,
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 3,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFC1121F),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Opens cart as a separate page with back navigation.
class CartBadgeButton extends StatelessWidget {
  const CartBadgeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 4,
      ),
      child: IconButton(
        tooltip: 'الذهاب للسلة',
        onPressed: () => context.push('/cart/view'),
        icon: CartQuantityBadge(
          child: SvgPicture.asset(
            'assets/icons/cart/shopping-cart.svg',
            width: 24,
            height: 24,
          ),
        ),
      ),
    );
  }
}

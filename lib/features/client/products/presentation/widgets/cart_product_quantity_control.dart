import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qitai/core/constants/colors.dart';
import 'package:qitai/core/widgets/confirmation_dialog.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/domain/entities/cart_item.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_success_notice.dart';
import 'package:qitai/features/client/cart/presentation/providers/remote_cart_notifier.dart';

/// Shared cart control for product cards.
/// Cart quantity always comes from the backend cart state.
class CartProductQuantityControl extends ConsumerStatefulWidget {
  const CartProductQuantityControl({
    super.key,
    required this.productId,
    required this.stock,
  });

  final int productId;
  final int stock;

  @override
  ConsumerState<CartProductQuantityControl> createState() =>
      _CartProductQuantityControlState();
}

class _CartProductQuantityControlState
    extends ConsumerState<CartProductQuantityControl> {
  bool _isUpdating = false;

  Future<void> _mutate(
    Future<void> Function(bool isAuthenticated) operation, {
    bool notifyAdded = false,
  }) async {
    if (_isUpdating) return;

    setState(() => _isUpdating = true);

    try {
      final isAuthenticated = ref.read(authProvider) is Authenticated;
      await operation(isAuthenticated);
      if (mounted && notifyAdded) {
        CartSuccessNotice.show(context, message: 'تمت الإضافة إلى السلة');
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('تعذر تحديث السلة، حاول مرة أخرى')),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdating = false);
      }
    }
  }

  Future<void> _add() => _mutate((isAuthenticated) {
    return ref
        .read(remoteCartProvider(isAuthenticated).notifier)
        .addItem(productId: widget.productId, quantity: 1);
  }, notifyAdded: true);

  Future<void> _increase(CartItem item) => _mutate((isAuthenticated) {
    return ref
        .read(remoteCartProvider(isAuthenticated).notifier)
        .updateItem(
          cartItemId: item.id,
          productId: widget.productId,
          quantity: item.quantity + 1,
        );
  });

  Future<void> _decrease(CartItem item) async {
    if (_isUpdating) return;

    if (item.quantity > 1) {
      await _mutate(
        (isAuthenticated) => ref
            .read(remoteCartProvider(isAuthenticated).notifier)
            .updateItem(
              cartItemId: item.id,
              productId: widget.productId,
              quantity: item.quantity - 1,
            ),
      );
      return;
    }

    setState(() => _isUpdating = true);
    try {
      final wasAuthenticated = ref.read(authProvider) is Authenticated;
      final confirmed = await ConfirmationDialog.show(
        context: context,
        title: 'حذف المنتج',
        message: 'هل تريد حذف هذا المنتج من السلة؟',
        confirmText: 'حذف',
      );

      if (confirmed != true || !mounted) return;
      if ((ref.read(authProvider) is Authenticated) != wasAuthenticated) return;

      final latestCart = await ref.read(
        remoteCartProvider(wasAuthenticated).future,
      );
      final latestItem = latestCart.items
          .where((entry) => entry.productId == widget.productId)
          .firstOrNull;
      if (latestItem == null ||
          latestItem.id != item.id ||
          latestItem.quantity != 1) {
        return;
      }

      await ref
          .read(remoteCartProvider(wasAuthenticated).notifier)
          .deleteItem(cartItemId: item.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(content: Text('تعذر حذف المنتج، حاول مرة أخرى')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);

    if (authState is AuthInitial) {
      return const _ActionButton(
        icon: Icons.add,
        tooltip: 'جاري تهيئة الجلسة',
        onPressed: null,
      );
    }

    final isAuthenticated = authState is Authenticated;
    final cartState = ref.watch(remoteCartProvider(isAuthenticated));

    if (cartState.isLoading && !cartState.hasValue) {
      return const _ActionButton(
        icon: Icons.add,
        tooltip: 'جاري تحميل السلة',
        onPressed: null,
      );
    }

    if (!cartState.hasValue) {
      return _ActionButton(
        icon: Icons.refresh,
        tooltip: 'إعادة تحميل السلة',
        onPressed: _isUpdating
            ? null
            : () => _mutate(
                (authenticated) => ref
                    .read(remoteCartProvider(authenticated).notifier)
                    .reload(),
              ),
      );
    }

    CartItem? item;

    for (final entry in cartState.requireValue.items) {
      if (entry.productId == widget.productId) {
        item = entry;
        break;
      }
    }

    if (item == null) {
      return _ActionButton(
        icon: Icons.add,
        tooltip: widget.stock > 0 ? 'إضافة للسلة' : 'المنتج غير متوفر',
        isUnavailable: widget.stock <= 0,
        onPressed: _isUpdating
            ? null
            : widget.stock <= 0
            ? () => CartSuccessNotice.showStockUnavailable(context)
            : _add,
      );
    }

    final effectiveStock = item.stock >= 0 ? item.stock : widget.stock;

    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      children: [
        _ActionButton(
          icon: Icons.add,
          tooltip: 'زيادة الكمية',
          onPressed: _isUpdating
              ? null
              : () {
                  if (item!.quantity >= effectiveStock) {
                    CartSuccessNotice.showStockUnavailable(context);
                    return;
                  }
                  _increase(item);
                },
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 24,
          child: Text(
            '${item.quantity}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryText,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _ActionButton(
          icon: Icons.remove,
          tooltip: item.quantity == 1 ? 'إزالة من السلة' : 'تقليل الكمية',
          isRemove: true,
          onPressed: _isUpdating ? null : () => _decrease(item!),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isRemove = false,
    this.isUnavailable = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool isRemove;
  final bool isUnavailable;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: !enabled || isUnavailable
            ? AppColors.disabledButton
            : isRemove
            ? const Color(0xFFF9E7E9)
            : AppColors.primaryButton,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: isRemove && enabled
                  ? Border.all(color: AppColors.errorText)
                  : null,
            ),
            child: Icon(
              icon,
              size: 20,
              color: enabled && isRemove
                  ? AppColors.errorText
                  : AppColors.whiteText,
            ),
          ),
        ),
      ),
    );
  }
}

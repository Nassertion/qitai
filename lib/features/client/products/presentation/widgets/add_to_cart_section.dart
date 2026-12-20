import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qitai/core/constants/colors.dart';
import 'package:qitai/core/constants/text_styles.dart';
import 'package:qitai/core/widgets/page_padding.dart';
import 'package:qitai/core/widgets/confirmation_dialog.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/domain/entities/cart_item.dart';
import 'package:qitai/features/client/cart/presentation/providers/remote_cart_notifier.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_success_notice.dart';
import 'package:qitai/features/client/products/domain/entities/product_detail.dart';
import 'package:qitai/features/client/products/presentation/widgets/quantity_widget.dart';

class AddToCartSection extends ConsumerStatefulWidget {
  const AddToCartSection({super.key, required this.product});

  final ProductDetail product;

  @override
  ConsumerState<AddToCartSection> createState() => _AddToCartSectionState();
}

class _AddToCartSectionState extends ConsumerState<AddToCartSection> {
  int _requestedQuantity = 1;
  bool _busy = false;

  Future<void> _add(bool isAuthenticated, int quantity) async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      await ref
          .read(remoteCartProvider(isAuthenticated).notifier)
          .addItem(productId: widget.product.id, quantity: quantity);

      if (!mounted) return;

      setState(() => _requestedQuantity = 1);

      CartSuccessNotice.show(context, message: 'تمت إضافة المنتج إلى السلة');
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذرت إضافة المنتج للسلة، حاول مرة أخرى'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _removeFromCart({
    required CartItem item,
    required bool isAuthenticated,
  }) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final confirmed = await ConfirmationDialog.show(
        context: context,
        title: 'حذف المنتج',
        message: 'هل تريد حذف هذا المنتج من السلة؟',
        confirmText: 'حذف',
      );
      if (confirmed != true || !mounted) return;
      if ((ref.read(authProvider) is Authenticated) != isAuthenticated) return;

      final cart = await ref.read(remoteCartProvider(isAuthenticated).future);
      final latestItem = cart.items
          .where((entry) => entry.productId == widget.product.id)
          .firstOrNull;
      if (latestItem == null ||
          latestItem.id != item.id ||
          latestItem.quantity != 1) {
        return;
      }

      await ref
          .read(remoteCartProvider(isAuthenticated).notifier)
          .deleteItem(cartItemId: item.id);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر حذف المنتج، حاول مرة أخرى')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _editQuantity({
    required bool isAuthenticated,
    required CartItem? item,
    required int initialQuantity,
    required int stock,
  }) async {
    if (_busy) return;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.inputFieldAndCards,
      isScrollControlled: true,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (_) => QuantityWidget(
        initialQuantity: initialQuantity,
        maxQuantity: stock,
        unitPrice: widget.product.price,
        onConfirm: (quantity) async {
          if ((ref.read(authProvider) is Authenticated) != isAuthenticated) {
            throw StateError('Cart session changed.');
          }

          if (item == null) {
            // Choosing a quantity for a product not yet in the cart.
            if (mounted) {
              setState(() => _requestedQuantity = quantity);
            }
            return;
          }

          final notifier = ref.read(
            remoteCartProvider(isAuthenticated).notifier,
          );

          final latestCart = await ref.read(
            remoteCartProvider(isAuthenticated).future,
          );

          final latestItem = latestCart.items
              .where((entry) => entry.productId == widget.product.id)
              .firstOrNull;

          if (latestItem == null) {
            throw StateError('Product was removed from cart.');
          }

          if (quantity != latestItem.quantity) {
            await notifier.updateItem(
              cartItemId: latestItem.id,
              productId: widget.product.id,
              quantity: quantity,
            );
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final ready = authState is! AuthInitial;
    final isAuthenticated = authState is Authenticated;

    final cartAsync = ready
        ? ref.watch(remoteCartProvider(isAuthenticated))
        : null;

    final cart = cartAsync?.asData?.value;

    final item = cart?.items
        .where((entry) => entry.productId == widget.product.id)
        .firstOrNull;

    final hasCartError = ready && cartAsync != null && cartAsync.hasError;

    final loading = !ready || (cart == null && !hasCartError);

    final stock = item == null
        ? widget.product.stock
        : item.stock < widget.product.stock
        ? item.stock
        : widget.product.stock;

    final quantity = item?.quantity ?? _requestedQuantity;

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.border)),
        color: AppColors.backgroundColor,
      ),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: AppPagePadding(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (item != null) ...[
              Text(
                'في سلتك ${item.quantity} من هذا المنتج',
                style: AppTextStyles.regularOverline.copyWith(
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(height: 8),
            ],

            if (hasCartError)
              TextButton(
                onPressed: () =>
                    ref.invalidate(remoteCartProvider(isAuthenticated)),
                child: const Text('تعذر تحميل السلة — إعادة المحاولة'),
              ),

            Row(
              children: [
                Expanded(
                  flex: 13,
                  child: _QuantitySelector(
                    quantity: quantity,
                    enabled: !_busy && !loading && !hasCartError,
                    onPlus: () {
                      if (quantity >= stock) {
                        CartSuccessNotice.showStockUnavailable(context);
                        return;
                      }
                      if (item != null) {
                        _editQuantity(
                          isAuthenticated: isAuthenticated,
                          item: item,
                          initialQuantity: quantity + 1,
                          stock: stock,
                        );
                      } else {
                        setState(() => _requestedQuantity++);
                      }
                    },
                    onMinus: () {
                      if (quantity <= 1) {
                        if (item != null) {
                          _removeFromCart(
                            item: item,
                            isAuthenticated: isAuthenticated,
                          );
                        }
                        return;
                      }

                      if (item != null) {
                        _editQuantity(
                          isAuthenticated: isAuthenticated,
                          item: item,
                          initialQuantity: quantity - 1,
                          stock: stock,
                        );
                      } else {
                        setState(() => _requestedQuantity--);
                      }
                    },
                    onQuantityTap: () => _editQuantity(
                      isAuthenticated: isAuthenticated,
                      item: item,
                      initialQuantity: quantity,
                      stock: stock,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 19,
                  child: SizedBox(
                    height: 50,
                    child: item != null
                        ? OutlinedButton(
                            onPressed: () => context.go('/cart'),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(
                                color: AppColors.primaryButton,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              'الذهاب للسلة',
                              style: AppTextStyles.boldBody.copyWith(
                                color: AppColors.primaryButton,
                              ),
                            ),
                          )
                        : ElevatedButton(
                            onPressed: _busy || loading || hasCartError
                                ? null
                                : stock < 1 || quantity > stock
                                ? () => CartSuccessNotice.showStockUnavailable(
                                    context,
                                  )
                                : () => _add(isAuthenticated, quantity),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: stock < 1 || quantity > stock
                                  ? AppColors.disabledButton
                                  : AppColors.primaryButton,
                              foregroundColor: AppColors.whiteText,
                              disabledBackgroundColor: AppColors.disabledButton,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              _busy ? 'جارٍ الإضافة...' : 'أضف للسلة',
                              style: AppTextStyles.boldBody.copyWith(
                                color: AppColors.whiteText,
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),

            if (item == null && quantity > stock && !loading && !hasCartError)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'الكمية المطلوبة غير متوفرة حاليًا',
                  style: AppTextStyles.regularOverline.copyWith(
                    color: AppColors.errorText,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuantitySelector extends StatelessWidget {
  const _QuantitySelector({
    required this.quantity,
    required this.enabled,
    required this.onPlus,
    required this.onMinus,
    required this.onQuantityTap,
  });

  final int quantity;
  final bool enabled;
  final VoidCallback onPlus;
  final VoidCallback onMinus;
  final VoidCallback onQuantityTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: AppColors.inputFieldAndCards,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: IconButton(
              tooltip: 'زيادة',
              onPressed: enabled ? onPlus : null,
              icon: const Icon(Icons.add),
              padding: EdgeInsets.zero,
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: enabled ? onQuantityTap : null,
              child: Center(
                child: Text('$quantity', style: AppTextStyles.semiBoldBody),
              ),
            ),
          ),
          Expanded(
            child: IconButton(
              tooltip: 'نقصان',
              onPressed: enabled ? onMinus : null,
              icon: const Icon(Icons.remove),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

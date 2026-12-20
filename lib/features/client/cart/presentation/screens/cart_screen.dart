import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:qitai/core/constants/colors.dart';
import 'package:qitai/core/constants/text_styles.dart';
import 'package:qitai/core/widgets/app_bar_widget.dart';
import 'package:qitai/core/widgets/confirmation_dialog.dart';
import 'package:qitai/core/widgets/empty_data_widget.dart';
import 'package:qitai/core/widgets/page_padding.dart';
import 'package:qitai/features/client/cart/domain/entities/local_cart_item.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/presentation/providers/remote_cart_notifier.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_item_widget.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_success_notice.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({
    super.key,
    this.showBackButton = false,
  });

  final bool showBackButton;

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  bool _isMutating = false;
  bool _isEditMode = false;

  void _toggleEditMode() {
    if (_isMutating) return;

    setState(() {
      _isEditMode = !_isEditMode;
    });
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/cart');
    }
  }

  Future<void> _runMutation(
    Future<void> Function() operation,
  ) async {
    if (_isMutating) return;

    setState(() => _isMutating = true);

    try {
      await operation();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'تعذر تحديث السلة، حاول مرة أخرى',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isMutating = false);
      }
    }
  }

  Future<void> _deleteItem(
    int cartItemId,
    bool isAuthenticated,
  ) async {
    if (_isMutating) return;

    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'حذف المنتج',
      message: 'هل تريد حذف هذا المنتج من السلة؟',
      confirmText: 'حذف',
    );

    if (confirmed != true ||
        !mounted ||
        (ref.read(authProvider) is Authenticated) !=
            isAuthenticated) {
      return;
    }

    await _runMutation(
      () => ref
          .read(
            remoteCartProvider(isAuthenticated).notifier,
          )
          .deleteItem(cartItemId: cartItemId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated =
        ref.watch(authProvider) is Authenticated;

    final cartAsync = ref.watch(
      remoteCartProvider(isAuthenticated),
    );

    final hasItems =
        cartAsync.asData?.value.items.isNotEmpty ?? false;

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: CustomAppbar(
        title: 'سلتي',
        leading: widget.showBackButton
            ? IconButton(
                tooltip: 'رجوع',
                onPressed: _goBack,
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        action: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'البحث عن منتجات',
              onPressed: () => context.push('/search'),
              icon: const Icon(Icons.search),
            ),
            if (hasItems)
              IconButton(
                tooltip:
                    _isEditMode ? 'إنهاء التعديل' : 'تعديل السلة',
                onPressed:
                    _isMutating ? null : _toggleEditMode,
                icon: Icon(
                  _isEditMode
                      ? Icons.check
                      : Icons.edit_outlined,
                ),
              ),
          ],
        ),
      ),
      body: cartAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'تعذر تحميل السلة، حاول مرة أخرى',
              ),
              TextButton(
                onPressed: () => ref.invalidate(
                  remoteCartProvider(isAuthenticated),
                ),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
        data: (cart) {
          if (cart.items.isEmpty) {
            return const AppPagePadding(
              child: EmptyDataWidget(
                img: 'assets/icons/status/empty-cart.svg',
                text: 'لاتوجد منتجات في السلة!',
                buttonText: 'اضافة للسلة',
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  16,
                  12,
                  16,
                  12,
                ),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text.rich(
                    TextSpan(
                      text: 'عدد المنتجات في السلة ',
                      children: [
                        TextSpan(
                          text: '(${cart.items.length})',
                          style: const TextStyle(
                            color: AppColors.actionText,
                          ),
                        ),
                      ],
                    ),
                    style: AppTextStyles.semiBoldBody.copyWith(
                      color: AppColors.primaryText,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: cart.items.length,
                  separatorBuilder: (_, _) =>
                      const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.border,
                  ),
                  itemBuilder: (context, index) {
                    final item = cart.items[index];

                    final displayItem = LocalCartItem(
                      productId: item.productId,
                      quantity: item.quantity,
                      name: item.name,
                      sku: item.sku,
                      partNumber: item.partNumber,
                      quality: '',
                      unitPrice: item.unitPrice,
                      imageUrl: item.imageUrl,
                    );

                    return CartItemWidget(
                      key: ValueKey(item.id),
                      item: displayItem,
                      showDeleteActions: _isEditMode,
                      isUpdating: _isMutating,
                      enableMutations: true,
                      onIncrement: () {
                        if (item.quantity >= item.stock) {
                          CartSuccessNotice
                              .showStockUnavailable(context);
                          return;
                        }

                        _runMutation(
                          () => ref
                              .read(
                                remoteCartProvider(
                                  isAuthenticated,
                                ).notifier,
                              )
                              .updateItem(
                                cartItemId: item.id,
                                productId: item.productId,
                                quantity: item.quantity + 1,
                              ),
                        );
                      },
                      onDecrement: () {
                        if (item.quantity <= 1) return;

                        _runMutation(
                          () => ref
                              .read(
                                remoteCartProvider(
                                  isAuthenticated,
                                ).notifier,
                              )
                              .updateItem(
                                cartItemId: item.id,
                                productId: item.productId,
                                quantity: item.quantity - 1,
                              ),
                        );
                      },
                      onDelete: () => _deleteItem(
                        item.id,
                        isAuthenticated,
                      ),
                    );
                  },
                ),
              ),
              _CartSubtotalBar(
                subtotal: cart.subtotal,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CartSubtotalBar extends StatelessWidget {
  const _CartSubtotalBar({
    required this.subtotal,
  });

  final int subtotal;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.backgroundColor,
        border: Border(
          top: BorderSide(
            color: AppColors.border,
          ),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        16,
        12,
        16,
        8,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'الإجمالي:',
                style: AppTextStyles.boldBody.copyWith(
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$subtotal',
                style: AppTextStyles.boldBody.copyWith(
                  color: AppColors.primaryText,
                ),
              ),
              const SizedBox(width: 2),
              SvgPicture.asset(
                'assets/icons/common/saudi-riyal.svg',
                width: 16,
                height: 16,
              ),
            ],
          ),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 165,
              ),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor:
                        AppColors.primaryButton,
                    disabledBackgroundColor:
                        AppColors.primaryButton,
                    disabledForegroundColor:
                        AppColors.whiteText,
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'اذهب للدفع',
                    style: AppTextStyles.boldBody.copyWith(
                      color: AppColors.whiteText,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
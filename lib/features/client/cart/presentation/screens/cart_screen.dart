import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:qitai/core/constants/colors.dart';
import 'package:qitai/core/constants/text_styles.dart';
import 'package:qitai/core/widgets/app_bar_widget.dart';
import 'package:qitai/core/widgets/empty_data_widget.dart';
import 'package:qitai/core/widgets/page_padding.dart';
import 'package:qitai/features/client/cart/domain/entities/local_cart_item.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/presentation/providers/remote_cart_notifier.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_item_widget.dart';

class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  @override
  Widget build(BuildContext context) {
    final isAuthenticated = ref.watch(authProvider) is Authenticated;
    final cartAsync = ref.watch(remoteCartProvider(isAuthenticated));

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      appBar: CustomAppbar(
        title: 'سلتي',
        action: IconButton(
          padding: const EdgeInsets.only(left: 4),
          onPressed: () {},
          icon: SvgPicture.asset(
            'assets/icons/search-normal.svg',
            width: 24,
            height: 24,
            colorFilter: const ColorFilter.mode(
              AppColors.primaryText,
              BlendMode.srcIn,
            ),
          ),
        ),
      ),
      body: cartAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('تعذر تحميل السلة، حاول مرة أخرى'),
              TextButton(
                onPressed: () =>
                    ref.invalidate(remoteCartProvider(isAuthenticated)),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
        data: (cart) {
          if (cart.items.isEmpty) {
            return const AppPagePadding(
              child: EmptyDataWidget(
                img: 'assets/icons/cart.svg',
                text: 'لاتوجد منتجات في السلة!',
                buttonText: 'اضافة للسلة',
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: EdgeInsets.zero,
                  itemCount: cart.items.length,
                  separatorBuilder: (_, _) => const Divider(
                    height: 1,
                    thickness: 1,
                    color: AppColors.border,
                  ),
                  itemBuilder: (context, index) {
                    final item = cart.items[index];
                    // Presentation-only adapter. No data is written locally.
                    final displayItem = LocalCartItem(
                      productId: item.productId,
                      quantity: item.quantity,
                      name: item.name,
                      sku: item.sku,
                      partNumber: item.partNumber,
                      quality: '', // Backend has not supplied quality yet.
                      unitPrice: item.unitPrice,
                      imageUrl: item.imageUrl,
                    );

                    return CartItemWidget(
                      key: ValueKey(item.id),
                      item: displayItem,
                      enableMutations: false,
                      onIncrement: () {},
                      onDecrement: () {},
                      onDelete: () async {},
                    );
                  },
                ),
              ),
              _CartSubtotalBar(subtotal: cart.subtotal),
            ],
          );
        },
      ),
    );
  }
}

class _CartSubtotalBar extends StatelessWidget {
  const _CartSubtotalBar({required this.subtotal});

  final int subtotal;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.backgroundColor,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
              SvgPicture.asset('assets/icons/SR.svg', width: 16, height: 16),
            ],
          ),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 165),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    elevation: 0,
                    backgroundColor: AppColors.primaryButton,
                    disabledBackgroundColor: AppColors.primaryButton,
                    disabledForegroundColor: AppColors.whiteText,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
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

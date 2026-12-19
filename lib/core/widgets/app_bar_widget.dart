
import 'package:flutter/material.dart';
import 'package:qitai/core/constants/colors.dart';
import 'package:qitai/core/constants/text_styles.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_badge_button.dart';

class CustomAppbar extends StatelessWidget
    implements PreferredSizeWidget {
  const CustomAppbar({
    super.key,
    required this.title,
    this.action,
    this.showCartBadge = false,
    this.leading,
  });

  final String title;
  final Widget? action;
  final bool showCartBadge;
  final Widget? leading;

  @override
  Size get preferredSize =>
      const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.backgroundColor,
      leading: leading,
      title: Text(
        title,
        style: AppTextStyles.boldSubtitle.copyWith(
          color: AppColors.primaryText,
        ),
      ),
      centerTitle: true,
      actions: [
        ?action,
        if (showCartBadge) const CartBadgeButton(),
      ],
    );
  }
}

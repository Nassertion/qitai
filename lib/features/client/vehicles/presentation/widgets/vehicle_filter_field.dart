import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:qitai/core/constants/colors.dart';
import 'package:qitai/core/constants/text_styles.dart';

class VehicleFilterField extends StatelessWidget {
  final String title;
  final VoidCallback? onTap;
  final bool isSelectedStyle;
  final VoidCallback? onDelete;
  final bool? isValueSelected;

  const VehicleFilterField({
    super.key,
    required this.title,
    this.onTap,
    this.isSelectedStyle = false,
    this.onDelete,
    this.isValueSelected,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 35,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelectedStyle ? AppColors.actionText : AppColors.border,
          ),
          borderRadius: BorderRadius.circular(12),
          color: AppColors.inputFieldAndCards,
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: isSelectedStyle || isValueSelected!
                    ? AppTextStyles.mediumOverline.copyWith(
                        color: isSelectedStyle
                            ? AppColors.actionText
                            : AppColors.primaryText,
                        height: 1,
                      )
                    : AppTextStyles.regularOverline.copyWith(
                        color: AppColors.secondaryText,
                      ),
              ),
              isSelectedStyle
                  ? GestureDetector(
                      onTap: onDelete,
                      child: SvgPicture.asset(
                        "assets/icons/common/close-circle.svg",
                      ),
                    )
                  : SvgPicture.asset(
                      "assets/icons/common/chevron-down.svg",
                      height: 16,
                      width: 16,
                    ),
            ],
          ),
        ),
      ),
    );
  }
}

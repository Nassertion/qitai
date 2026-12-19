import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:qitai/core/constants/spaces.dart';
import 'package:qitai/core/constants/text_styles.dart';
import 'package:qitai/core/widgets/button_widget.dart';

class EmptyDataWidget extends StatelessWidget {
  const EmptyDataWidget({
    super.key,
    required this.img,
    required this.text,
    this.buttonText,
    this.onButtonPressed,
  });
  final String img;
  final String text;
  final String? buttonText;
  final VoidCallback? onButtonPressed;
  //ontab
  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: Transform.translate(
        offset: Offset(0, -50),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          //in case no orders
          children: [
            //"assets/icons/status/empty-orders.svg"
            SizedBox(height: 100, width: 130, child: SvgPicture.asset(img)),
            h16,
            Text(text, style: AppTextStyles.boldSubtitle),
            if (buttonText != null) ...[
              SizedBox(height: 48),
              ButtonWidget(text: buttonText!, onPressed: onButtonPressed),
            ],
          ],
        ),
      ),
    );
  }
}

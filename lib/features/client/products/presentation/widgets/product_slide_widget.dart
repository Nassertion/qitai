import 'package:flutter/material.dart';
import 'package:qitai/core/constants/colors.dart';
import 'package:qitai/features/client/products/domain/entities/product_image.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

class ProductSlideWidget extends StatefulWidget {
  const ProductSlideWidget({
    super.key,
    required this.images,
  });

  final List<ProductImage> images;

  @override
  State<ProductSlideWidget> createState() =>
      _ProductSlideWidgetState();
}

class _ProductSlideWidgetState extends State<ProductSlideWidget> {
  final PageController _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = [...widget.images]..sort((a, b) {
      if (a.isPrimary != b.isPrimary) {
        return a.isPrimary ? -1 : 1;
      }
      return a.sortOrder.compareTo(b.sortOrder);
    });

    if (images.isEmpty) {
      return const SizedBox(
        height: 240,
        child: Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            size: 44,
            color: AppColors.disabledText,
          ),
        ),
      );
    }

    return Column(
      children: [
        SizedBox(
          height: 240,
          child: PageView.builder(
            controller: _controller,
            itemCount: images.length,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Image.network(
                images[index].url,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    size: 44,
                    color: AppColors.disabledText,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (images.length > 1)
          SmoothPageIndicator(
            controller: _controller,
            count: images.length,
            effect: const WormEffect(
              dotHeight: 6,
              dotWidth: 6,
              spacing: 6,
            ),
          ),
      ],
    );
  }
}
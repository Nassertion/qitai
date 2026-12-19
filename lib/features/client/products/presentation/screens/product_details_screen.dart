import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qitai/core/constants/spaces.dart';
import 'package:qitai/core/widgets/app_bar_widget.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_badge_button.dart';
import 'package:qitai/features/client/products/presentation/provider/product_detail_provider.dart';
import 'package:qitai/features/client/products/presentation/widgets/add_to_cart_section.dart';
import 'package:qitai/features/client/products/presentation/widgets/product_details_skeleton.dart';
import 'package:qitai/features/client/products/presentation/widgets/product_info_widget.dart';
import 'package:qitai/features/client/products/presentation/widgets/product_slide_widget.dart';
import 'package:qitai/features/client/products/presentation/widgets/similar_products_widget.dart';

class ProductDetailsScreen extends ConsumerWidget {
  const ProductDetailsScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productDetailAsync = ref.watch(productDetailProvider(id));

    return Scaffold(
      appBar: const CustomAppbar(
        title: 'تفاصيل المنتج',
        action: CartBadgeButton(),
      ),
      bottomNavigationBar: productDetailAsync.when(
        data: (product) => SafeArea(
          top: false,
          child: AddToCartSection(
            key: ValueKey(product.id),
            product: product,
          ),
        ),
        loading: () => const SizedBox.shrink(),
        error: (_, _) => const SizedBox.shrink(),
      ),
      body: productDetailAsync.when(
        loading: () => const ProductDetailsSkeleton(),
        error: (error, _) => Center(child: Text(error.toString())),
        data: (product) => ListView(
          children: [
            ProductSlideWidget(images: product.images),
            h16,
            ProductInfoWidget(product: product),
            h16,
            SimilarProductsWidget(productId: product.id),
            h12,
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:qitai/core/widgets/bottom_nav_bar_widget.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_notifier.dart';
import 'package:qitai/features/client/auth/presentation/providers/auth_state.dart';
import 'package:qitai/features/client/cart/domain/entities/cart.dart';
import 'package:qitai/features/client/cart/domain/repositories/cart_repository.dart';
import 'package:qitai/features/client/cart/presentation/providers/cart_repository_provider.dart';
import 'package:qitai/features/client/cart/presentation/screens/cart_screen.dart';
import 'package:qitai/features/client/cart/presentation/widgets/cart_badge_button.dart';
import 'package:qitai/features/client/search/presentation/screens/search_screen.dart';
import 'package:qitai/features/client/vehicles/domain/entities/car_brand.dart';
import 'package:qitai/features/client/vehicles/domain/entities/car_model.dart';
import 'package:qitai/features/client/vehicles/domain/entities/car_year.dart';
import 'package:qitai/features/client/vehicles/domain/repositories/vehicle_repository.dart';
import 'package:qitai/features/client/vehicles/presentation/provider/vehicle_provider.dart';
import 'package:qitai/routes/app_router.dart';

class _FakeCartRepository implements CartRepository {
  Cart get emptyCart => Cart(
    id: 1,
    cartId: 1,
    itemsCount: 0,
    subtotal: 0,
    items: [],
  );

  @override
  Future<Cart> getCart({
    required bool isAuthenticated,
  }) async {
    return emptyCart;
  }

  @override
  Future<Cart> addItem({
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    return emptyCart;
  }

  @override
  Future<Cart> updateItem({
    required int cartItemId,
    required int productId,
    required int quantity,
    required bool isAuthenticated,
  }) async {
    return emptyCart;
  }

  @override
  Future<Cart> deleteItem({
    required int cartItemId,
    required bool isAuthenticated,
  }) async {
    return emptyCart;
  }

  @override
  Future<Cart> clearCart({
    required bool isAuthenticated,
  }) async {
    return emptyCart;
  }
}

class _FakeVehicleRepository implements VehicleRepository {
  @override
  Future<List<CarBrand>> getCarBrands() async => [];

  @override
  Future<List<CarModel>> getCarModels({
    required int brandId,
  }) async => [];

  @override
  Future<List<CarYear>> getCarYears({
    required int modelId,
  }) async => [];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'cart navigation works without duplicate page keys',
    (tester) async {
      tester.view.physicalSize = const Size(430, 930);
      tester.view.devicePixelRatio = 1;

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // Start outside ShellRoute, as in normal search navigation.
      appRouter.go('/search');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWithValue(
              const Unauthenticated(),
            ),
            cartRepositoryProvider.overrideWith(
              (ref) => _FakeCartRepository(),
            ),
            vehicleRepositoryProvider.overrideWith(
              (ref) => _FakeVehicleRepository(),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: appRouter,
            builder: (context, child) => Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Search must show the shared cart action.
      expect(
        find.byType(SearchScreen),
        findsOneWidget,
      );
      expect(
        find.byType(CartBadgeButton),
        findsOneWidget,
      );

      // Open cart from the top button.
      await tester.tap(
        find.byType(CartBadgeButton),
      );
      await tester.pumpAndSettle();

      expect(
        find.byType(CartScreen),
        findsOneWidget,
      );
      expect(
        find.byType(BottomFloatingNavBar),
        findsOneWidget,
      );
      expect(
        find.byTooltip('رجوع'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Back must return to the original Search screen.
      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();

      expect(
        find.byType(SearchScreen),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      // Open cart again, then switch to the normal cart tab.
      await tester.tap(
        find.byType(CartBadgeButton),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('سلتي').last);
      await tester.pumpAndSettle();

      expect(
        find.byType(CartScreen),
        findsOneWidget,
      );
      expect(
        find.byType(BottomFloatingNavBar),
        findsOneWidget,
      );

      // Normal cart tab should have no explicit Back button.
      expect(
        find.byTooltip('رجوع'),
        findsNothing,
      );
      expect(tester.takeException(), isNull);

      // Repeat navigation to catch page-key regressions.
      appRouter.go('/search');
      await tester.pumpAndSettle();

      await tester.tap(
        find.byType(CartBadgeButton),
      );
      await tester.pumpAndSettle();

      expect(
        find.byType(CartScreen),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('رجوع'));
      await tester.pumpAndSettle();

      expect(
        find.byType(SearchScreen),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

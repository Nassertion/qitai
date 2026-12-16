import 'package:flutter_test/flutter_test.dart';
import 'package:qitai/features/client/user/cars/data/models/user_car_model.dart';

void main() {
  Map<String, dynamic> carJson({
    String? nickname,
    dynamic attributes = const [],
  }) {
    return {
      'id': 26,
      'nickname': nickname,
      'is_default': true,
      'vin': 'TESTVIN1234567890',
      'brand': {
        'id': 6,
        'name': 'مازدا',
      },
      'model': {
        'id': 56,
        'name': 'MX-5',
      },
      'year': {
        'id': 555,
        'year': 2020,
      },
      'attributes': attributes,
      'created_at': '2026-11-04T15:07:06.000000Z',
      'updated_at': '2026-11-04T15:07:12.000000Z',
    };
  }

  group('UserCarModel', () {
    test('parses current API response', () {
      final car = UserCarModel.fromJson(carJson());

      expect(car.id, 26);
      expect(car.userId, isNull);
      expect(car.vehicleId, isNull);
      expect(car.isDefault, isTrue);
      expect(car.vehicle.id, isNull);

      expect(car.vehicle.brandId, 6);
      expect(car.vehicle.brandName, 'مازدا');
      expect(car.vehicle.modelId, 56);
      expect(car.vehicle.modelName, 'MX-5');
      expect(car.vehicle.yearId, 555);
      expect(car.vehicle.year, 2020);
    });

    test('uses model and year when nickname is null', () {
      final car = UserCarModel.fromJson(
        carJson(),
      ).toEntity();

      expect(car.displayName, 'MX-5 2020');
    });

    test('uses model and year when nickname is empty', () {
      final car = UserCarModel.fromJson(
        carJson(nickname: '   '),
      ).toEntity();

      expect(car.displayName, 'MX-5 2020');
    });

    test('prefers custom nickname', () {
      final car = UserCarModel.fromJson(
        carJson(nickname: 'سيارتي'),
      ).toEntity();

      expect(car.displayName, 'سيارتي');
    });

    test('empty attributes list becomes empty attribute values', () {
      final car = UserCarModel.fromJson(
        carJson(attributes: []),
      );

      expect(
        car.toEntity().vehicle.attributeValues,
        isEmpty,
      );
    });

    test('preserves map attributes for editing', () {
      final car = UserCarModel.fromJson(
        carJson(
          attributes: {
            'engine_capacity': '2.0',
            'transmission': 'أوتوماتيك',
          },
        ),
      );

      expect(car.vehicle.attributes, isEmpty);

      expect(car.vehicle.attributeValues, {
        'engine_capacity': '2.0',
        'transmission': 'أوتوماتيك',
      });

      expect(
        car.toEntity().vehicle.attributeValues['engine_capacity'],
        '2.0',
      );

      expect(
        car.toEntity().displayName,
        'MX-5 2020',
      );
    });
  });
}
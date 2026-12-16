import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qitai/features/client/user/cars/data/datasources/user_car_remote_data_source.dart';
import 'package:qitai/features/client/user/cars/data/models/update_user_car_request_model.dart';
import 'package:qitai/features/client/user/cars/data/models/user_car_request_model.dart';

void main() {
  late Dio dio;
  late UserCarRemoteDataSource dataSource;
  late dynamic responseBody;
  late RequestOptions lastRequest;

  setUp(() {
    dio = Dio(
      BaseOptions(
        baseUrl: 'https://allqetayy.com/api/v1',
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          lastRequest = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: responseBody,
            ),
          );
        },
      ),
    );

    dataSource = UserCarRemoteDataSource(dio);
  });

  tearDown(() {
    dio.close(force: true);
  });

  group('getUserCars', () {
    test('parses current wrapped API response', () async {
      responseBody = {
        'data': [
          {
            'id': 26,
            'nickname': 'My Mazda',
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
            'attributes': [],
            'created_at': '2026-11-04T15:07:06.000000Z',
            'updated_at': '2026-11-04T15:07:12.000000Z',
          },
        ],
      };

      final cars = await dataSource.getUserCars();

      expect(cars, hasLength(1));

      final car = cars.single;

      expect(car.id, 26);
      expect(car.nickname, 'My Mazda');
      expect(car.isDefault, isTrue);

      expect(car.userId, isNull);
      expect(car.vehicleId, isNull);
      expect(car.vehicle.id, isNull);

      expect(car.vehicle.brandId, 6);
      expect(car.vehicle.modelId, 56);
      expect(car.vehicle.yearId, 555);
      expect(car.vehicle.attributes, isEmpty);
    });

    test('returns empty list for empty data', () async {
      responseBody = {
        'data': <dynamic>[],
      };

      final cars = await dataSource.getUserCars();

      expect(cars, isEmpty);
    });

    test('temporarily tolerates map attributes', () async {
      responseBody = {
        'data': [
          {
            'id': 23,
            'nickname': null,
            'is_default': false,
            'vin': 'TESTVIN1234567890',
            'brand': {
              'id': 1,
              'name': 'تويوتا',
            },
            'model': {
              'id': 1,
              'name': 'كامري',
            },
            'year': {
              'id': 8,
              'year': 2023,
            },
            'attributes': {
              'engine_capacity': '2.0',
              'transmission': 'أوتوماتيك',
            },
          },
        ],
      };

      final cars = await dataSource.getUserCars();

      expect(cars, hasLength(1));
      expect(cars.single.vehicle.brandId, 1);
      expect(cars.single.vehicle.modelId, 1);
      expect(cars.single.vehicle.yearId, 8);

      expect(cars.single.vehicle.attributes, isEmpty);
      expect(cars.single.vehicle.attributeValues, {
        'engine_capacity': '2.0',
        'transmission': 'أوتوماتيك',
      });
    });

    test(
      'converts current response into domain entity',
      () async {
        responseBody = {
          'data': [
            {
              'id': 26,
              'nickname': 'My Mazda',
              'is_default': true,
              'vin': 'TESTVIN1234567890',
              'brand': {'id': 6, 'name': 'مازدا'},
              'model': {'id': 56, 'name': 'MX-5'},
              'year': {'id': 555, 'year': 2020},
              'attributes': [],
            },
          ],
        };

        final entity =
            (await dataSource.getUserCars()).single.toEntity();

        expect(entity.id, 26);
        expect(entity.isDefault, isTrue);
        expect(entity.vehicle.brandId, 6);
        expect(entity.vehicle.modelId, 56);
        expect(entity.vehicle.yearId, 555);
        expect(entity.vehicleId, isNull);
      },
    );
  });

  group('updateUserCar', () {
    test(
      'PATCH sends car ID, key/value attributes, and no default flag',
      () async {
        responseBody = {'message': 'updated'};

        await dataSource.updateUserCar(
          45,
          const UpdateUserCarRequestModel(
            brandId: 1,
            modelId: 1,
            yearId: 8,
            vin: 'SHUNGA254D7853000',
            nickname: 'my car',
            attributes: [
              UserCarRequestAttributeModel(
                key: 'engine_capacity',
                value: '2.0',
              ),
              UserCarRequestAttributeModel(
                key: 'transmission',
                value: 'عادي',
              ),
            ],
          ),
        );

        expect(lastRequest.method, 'PATCH');
        expect(lastRequest.path, '/my-cars/45');

        expect(lastRequest.data, {
          'brand_id': 1,
          'model_id': 1,
          'year_id': 8,
          'vin': 'SHUNGA254D7853000',
          'nickname': 'my car',
          'attributes': [
            {
              'key': 'engine_capacity',
              'value': '2.0',
            },
            {
              'key': 'transmission',
              'value': 'عادي',
            },
          ],
        });

        expect(
          (lastRequest.data as Map).containsKey('is_default'),
          false,
        );
      },
    );

    test('PATCH sends empty list for empty attributes', () async {
      responseBody = null;

      await dataSource.updateUserCar(
        45,
        const UpdateUserCarRequestModel(
          brandId: 1,
          modelId: 1,
          yearId: 8,
          vin: 'SHUNGA254D7853000',
          nickname: null,
          attributes: [],
        ),
      );

      expect(
        (lastRequest.data as Map)['attributes'],
        isEmpty,
      );

      expect(
        (lastRequest.data as Map)['attributes'],
        isA<List>(),
      );
    });
  });
}
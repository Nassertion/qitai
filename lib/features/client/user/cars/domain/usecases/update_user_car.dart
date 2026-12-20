import 'package:qitai/features/client/user/cars/domain/entities/user_car_attribute.dart';
import 'package:qitai/features/client/user/cars/domain/repositories/user_car_repository.dart';

class UpdateUserCar {
  final UserCarRepository repository;

  const UpdateUserCar(this.repository);

  Future<void> call({
    required int id,
    required int brandId,
    required int modelId,
    required int yearId,
    required String vin,
    String? nickname,
    required List<UserCarAttributeInput> attributes,
  }) => repository.updateUserCar(
    id: id,
    brandId: brandId,
    modelId: modelId,
    yearId: yearId,
    vin: vin,
    nickname: nickname,
    attributes: attributes,
  );
}

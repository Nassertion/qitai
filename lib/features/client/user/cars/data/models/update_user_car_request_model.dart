
import 'package:qitai/features/client/user/cars/data/models/user_car_request_model.dart';

class UpdateUserCarRequestModel {
  final int brandId;
  final int modelId;
  final int yearId;
  final String vin;
  final String? nickname;
  final List<UserCarRequestAttributeModel> attributes;

  const UpdateUserCarRequestModel({
    required this.brandId,
    required this.modelId,
    required this.yearId,
    required this.vin,
    required this.nickname,
    required this.attributes,
  });

  Map<String, dynamic> toJson() => {
    'brand_id': brandId,
    'model_id': modelId,
    'year_id': yearId,
    'vin': vin,
    'nickname': nickname,
    'attributes': attributes
        .map((attribute) => attribute.toJson())
        .toList(),
  };
}

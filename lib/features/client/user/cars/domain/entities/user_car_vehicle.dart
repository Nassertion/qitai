
import 'user_car_attribute.dart';

class UserCarVehicle {
  final int? id;

  final int brandId;
  final String? brandName;

  final int modelId;
  final String? modelName;

  final int yearId;
  final int? year;

  final String vin;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final List<UserCarAttribute> attributes;
  final Map<String, String> attributeValues;

  const UserCarVehicle({
    required this.id,
    required this.brandId,
    this.brandName,
    required this.modelId,
    this.modelName,
    required this.yearId,
    this.year,
    required this.vin,
    required this.createdAt,
    required this.updatedAt,
    required this.attributes,
    this.attributeValues = const {},
  });
}

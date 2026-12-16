import 'package:qitai/features/client/user/cars/data/models/user_car_attribute_model.dart';
import 'package:qitai/features/client/user/cars/domain/entities/user_car_vehicle.dart';

class UserCarVehicleModel {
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
  final List<UserCarAttributeModel> attributes;
  final Map<String, String> attributeValues;

  const UserCarVehicleModel({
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

  // Supports the previous nested vehicle response.
  factory UserCarVehicleModel.fromJson(Map<String, dynamic> json) {
    return UserCarVehicleModel(
      id: json['id'] as int?,
      brandId: json['brand_id'] as int,
      brandName: json['brand_name'] as String?,
      modelId: json['model_id'] as int,
      modelName: json['model_name'] as String?,
      yearId: json['year_id'] as int,
      year: json['year'] is int ? json['year'] as int : null,
      vin: json['vin'] as String,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      attributes: _parseAttributes(json['attributes']),
      attributeValues: _parseAttributeValues(json['attributes']),
    );
  }

  // Supports the current GET /my-cars response.
  factory UserCarVehicleModel.fromCarJson(Map<String, dynamic> json) {
    final brand = json['brand'] as Map<String, dynamic>;
    final model = json['model'] as Map<String, dynamic>;
    final yearData = json['year'] as Map<String, dynamic>;

    return UserCarVehicleModel(
      id: null,
      brandId: brand['id'] as int,
      brandName: brand['name'] as String?,
      modelId: model['id'] as int,
      modelName: model['name'] as String?,
      yearId: yearData['id'] as int,
      year: yearData['year'] as int?,
      vin: json['vin'] as String,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      attributes: _parseAttributes(json['attributes']),
      attributeValues: _parseAttributeValues(json['attributes']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.parse(value as String);
  }

  static List<UserCarAttributeModel> _parseAttributes(dynamic value) {
    if (value == null) return [];

    if (value is List) {
      return value
          .map(
            (item) =>
                UserCarAttributeModel.fromJson(item as Map<String, dynamic>),
          )
          .toList();
    }

    if (value is Map) {
      // The current API supplies key/value attributes without IDs.
      return [];
    }

    throw FormatException('Unsupported attributes type: ${value.runtimeType}');
  }

  static Map<String, String> _parseAttributeValues(dynamic value) {
    if (value == null) return {};

    if (value is Map) {
      return value.map(
        (key, item) => MapEntry(key.toString(), item.toString()),
      );
    }

    if (value is List) {
      if (value.isEmpty) return {};

      final result = <String, String>{};

      for (final item in value) {
        if (item is! Map) continue;

        final rawKey =
            item['key'] ??
            (item['attribute'] is Map ? item['attribute']['key'] : null);

        final rawValue = item['value'];

        if (rawKey != null && rawValue != null) {
          result[rawKey.toString()] = rawValue.toString();
        }
      }

      return result;
    }

    throw FormatException('Unsupported attributes type: ${value.runtimeType}');
  }

  UserCarVehicle toEntity() {
    return UserCarVehicle(
      id: id,
      brandId: brandId,
      brandName: brandName,
      modelId: modelId,
      modelName: modelName,
      yearId: yearId,
      year: year,
      vin: vin,
      createdAt: createdAt,
      updatedAt: updatedAt,
      attributes: attributes.map((item) => item.toEntity()).toList(),
      attributeValues: attributeValues,
    );
  }
}

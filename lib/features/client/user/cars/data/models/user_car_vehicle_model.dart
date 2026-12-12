
import 'package:qitai/features/client/user/cars/data/models/user_car_attribute_model.dart';
import 'package:qitai/features/client/user/cars/domain/entities/user_car_vehicle.dart';

class UserCarVehicleModel {
  final int? id;
  final int brandId;
  final int modelId;
  final int yearId;
  final String vin;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<UserCarAttributeModel> attributes;

  const UserCarVehicleModel({
    required this.id,
    required this.brandId,
    required this.modelId,
    required this.yearId,
    required this.vin,
    required this.createdAt,
    required this.updatedAt,
    required this.attributes,
  });

  // Legacy response containing a nested vehicle object.
  factory UserCarVehicleModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return UserCarVehicleModel(
      id: json['id'] as int?,
      brandId: json['brand_id'] as int,
      modelId: json['model_id'] as int,
      yearId: json['year_id'] as int,
      vin: json['vin'] as String,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      attributes: _parseAttributes(json['attributes']),
    );
  }

  // Current GET /my-cars response.
  factory UserCarVehicleModel.fromCarJson(
    Map<String, dynamic> json,
  ) {
    final brand = json['brand'] as Map<String, dynamic>;
    final model = json['model'] as Map<String, dynamic>;
    final year = json['year'] as Map<String, dynamic>;

    return UserCarVehicleModel(
      // The new response does not provide a vehicle ID.
      id: null,
      brandId: brand['id'] as int,
      modelId: model['id'] as int,
      yearId: year['id'] as int,
      vin: json['vin'] as String,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      attributes: _parseAttributes(json['attributes']),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) {
      return null;
    }

    return DateTime.parse(value as String);
  }

  static List<UserCarAttributeModel> _parseAttributes(
    dynamic value,
  ) {
    if (value == null) {
      return [];
    }

    if (value is List) {
      return value
          .map(
            (item) => UserCarAttributeModel.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();
    }

    if (value is Map) {
      // TEMPORARY:
      // The backend currently returns key-value attributes
      // instead of the legacy attribute objects.
      // Do not invent missing attribute IDs or metadata.
      // Attribute display is deferred until the API
      // response contract is finalized.
      return [];
    }

    throw FormatException(
      'Invalid user car attributes format: '
      '${value.runtimeType}',
    );
  }

  UserCarVehicle toEntity() {
    return UserCarVehicle(
      id: id,
      brandId: brandId,
      modelId: modelId,
      yearId: yearId,
      vin: vin,
      createdAt: createdAt,
      updatedAt: updatedAt,
      attributes: attributes
          .map((attribute) => attribute.toEntity())
          .toList(),
    );
  }
}

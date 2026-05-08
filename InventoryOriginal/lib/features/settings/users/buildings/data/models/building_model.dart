import '../../domain/entities/building.dart';

class BuildingModel extends Building {
  const BuildingModel({
    required super.id,
    required super.name,
    required super.address,
    super.isActive,
  });

  factory BuildingModel.fromJson(Map<String, dynamic> json) {
    return BuildingModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'address': address,
      'isActive': isActive,
    };
  }

  factory BuildingModel.fromEntity(Building entity) {
    return BuildingModel(
      id: entity.id,
      name: entity.name,
      address: entity.address,
      isActive: entity.isActive,
    );
  }
}

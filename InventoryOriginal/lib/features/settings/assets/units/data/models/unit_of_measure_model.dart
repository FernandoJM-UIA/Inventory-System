import '../../domain/entities/unit_of_measure.dart';

class UnitOfMeasureModel extends UnitOfMeasure {
  const UnitOfMeasureModel({
    required super.id,
    required super.name,
    required super.abbreviation,
    super.isActive,
  });

  factory UnitOfMeasureModel.fromJson(Map<String, dynamic> json) {
    return UnitOfMeasureModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      abbreviation: json['abbreviation']?.toString() ?? '',
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'abbreviation': abbreviation,
      'isActive': isActive,
    };
  }

  factory UnitOfMeasureModel.fromEntity(UnitOfMeasure entity) {
    return UnitOfMeasureModel(
      id: entity.id,
      name: entity.name,
      abbreviation: entity.abbreviation,
      isActive: entity.isActive,
    );
  }
}

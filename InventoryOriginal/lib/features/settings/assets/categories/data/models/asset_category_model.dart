import '../../domain/entities/asset_category.dart';

class AssetCategoryModel extends AssetCategory {
  const AssetCategoryModel({
    required super.id,
    required super.name,
    super.description,
    super.isActive,
  });

  factory AssetCategoryModel.fromJson(Map<String, dynamic> json) {
    return AssetCategoryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'isActive': isActive,
    };
  }

  factory AssetCategoryModel.fromEntity(AssetCategory category) {
    return AssetCategoryModel(
      id: category.id,
      name: category.name,
      description: category.description,
      isActive: category.isActive,
    );
  }
}

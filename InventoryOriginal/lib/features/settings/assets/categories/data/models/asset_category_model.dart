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
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      isActive: json['isActive'] ?? true,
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

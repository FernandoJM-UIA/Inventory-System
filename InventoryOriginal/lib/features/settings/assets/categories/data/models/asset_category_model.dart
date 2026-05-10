import '../../domain/entities/asset_category.dart';

class AssetCategoryModel extends AssetCategory {
  const AssetCategoryModel({
    required super.id,
    required super.name,
    super.isActive,
  });

  factory AssetCategoryModel.fromJson(Map<String, dynamic> json) {
    return AssetCategoryModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'isActive': isActive,
    };
  }

  factory AssetCategoryModel.fromEntity(AssetCategory category) {
    return AssetCategoryModel(
      id: category.id,
      name: category.name,
      isActive: category.isActive,
    );
  }
}

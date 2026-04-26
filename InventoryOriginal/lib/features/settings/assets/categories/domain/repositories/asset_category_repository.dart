import '../entities/asset_category.dart';

abstract class AssetCategoryRepository {
  Future<List<AssetCategory>> getCategories();
  Future<AssetCategory?> getCategoryById(String id);
  Future<void> createCategory(AssetCategory category);
  Future<void> updateCategory(AssetCategory category);
  Future<void> deleteCategory(String id);
}

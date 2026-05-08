import '../models/asset_category_model.dart';

abstract class AssetCategoryDatasource {
  Future<List<AssetCategoryModel>> getCategories();
  Future<AssetCategoryModel?> getCategoryById(String id);
  Future<void> createCategory(AssetCategoryModel category);
  Future<void> updateCategory(AssetCategoryModel category);
  Future<void> deleteCategory(String id);
}

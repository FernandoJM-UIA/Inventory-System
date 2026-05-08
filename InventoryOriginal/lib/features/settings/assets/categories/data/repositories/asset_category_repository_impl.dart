import '../../domain/entities/asset_category.dart';
import '../../domain/repositories/asset_category_repository.dart';
import '../models/asset_category_model.dart';
import '../datasources/asset_category_datasource.dart';



// Repository Implementation
class AssetCategoryRepositoryImpl implements AssetCategoryRepository {
  final AssetCategoryDatasource _datasource;

  AssetCategoryRepositoryImpl(this._datasource);

  @override
  Future<List<AssetCategory>> getCategories() async => await _datasource.getCategories();

  @override
  Future<AssetCategory?> getCategoryById(String id) async {
    return await _datasource.getCategoryById(id);
  }

  @override
  Future<void> createCategory(AssetCategory category) async {
    await _datasource.createCategory(AssetCategoryModel.fromEntity(category));
  }

  @override
  Future<void> updateCategory(AssetCategory category) async {
    await _datasource.updateCategory(AssetCategoryModel.fromEntity(category));
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _datasource.deleteCategory(id);
  }
}

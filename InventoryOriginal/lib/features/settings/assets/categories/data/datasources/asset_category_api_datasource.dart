import 'package:inventory_ibero/core/network/api_client.dart';
import 'asset_category_datasource.dart';
import '../models/asset_category_model.dart';

class AssetCategoryApiDataSource implements AssetCategoryDatasource {
  final ApiClient apiClient;

  AssetCategoryApiDataSource(this.apiClient);

  @override
  Future<List<AssetCategoryModel>> getCategories() async {
    final response = await apiClient.dio.get('/categories');
    final data = response.data['data'] as List;
    return data.map((json) => AssetCategoryModel.fromJson(json)).toList();
  }

  @override
  Future<AssetCategoryModel?> getCategoryById(String id) async {
    final response = await apiClient.dio.get('/categories/$id');
    return AssetCategoryModel.fromJson(response.data['data']);
  }

  @override
  Future<void> createCategory(AssetCategoryModel category) async {
    await apiClient.dio.post('/categories', data: {
      'id': category.id,
      'name': category.name,
    });
  }

  @override
  Future<void> updateCategory(AssetCategoryModel category) async {
    await apiClient.dio.put('/categories/${category.id}', data: {
      'name': category.name,
    });
  }

  @override
  Future<void> deleteCategory(String id) async {
    await apiClient.dio.delete('/categories/$id');
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/settings/assets/categories/domain/entities/asset_category.dart';
import 'package:inventory_ibero/features/settings/assets/categories/domain/repositories/asset_category_repository.dart';
import 'package:inventory_ibero/features/settings/assets/categories/data/repositories/asset_category_repository_impl.dart';
import 'package:inventory_ibero/features/settings/assets/categories/data/datasources/asset_category_datasource.dart';
import 'package:inventory_ibero/core/providers/network_providers.dart';
import 'package:inventory_ibero/features/settings/assets/categories/data/datasources/asset_category_api_datasource.dart';

// Datasource Provider
final assetCategoryDatasourceProvider = Provider<AssetCategoryDatasource>((ref) {
  return AssetCategoryApiDataSource(ref.watch(apiClientProvider));
});

// Repository Provider
final assetCategoryRepositoryProvider = Provider<AssetCategoryRepository>((ref) {
  final datasource = ref.watch(assetCategoryDatasourceProvider);
  return AssetCategoryRepositoryImpl(datasource);
});

// Controller (StateNotifier)
class AssetCategoryListController extends StateNotifier<AsyncValue<List<AssetCategory>>> {
  final AssetCategoryRepository _repository;

  AssetCategoryListController(this._repository) : super(const AsyncValue.loading()) {
    loadCategories();
  }

  Future<void> loadCategories() async {
    try {
      state = const AsyncValue.loading();
      final categories = await _repository.getCategories();
      state = AsyncValue.data(categories);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> createCategory(AssetCategory category) async {
    try {
      await _repository.createCategory(category);
      await loadCategories();
    } catch (e) {
      await loadCategories();
      rethrow;
    }
  }

  Future<void> updateCategory(AssetCategory category) async {
    try {
      await _repository.updateCategory(category);
      await loadCategories();
    } catch (e) {
      await loadCategories();
      rethrow;
    }
  }

  Future<void> deleteCategory(String id) async {
    try {
      await _repository.deleteCategory(id);
      await loadCategories();
    } catch (e) {
      await loadCategories();
      rethrow;
    }
  }
}

// Controller Provider
final assetCategoryListControllerProvider = StateNotifierProvider.autoDispose<AssetCategoryListController, AsyncValue<List<AssetCategory>>>((ref) {
  final repository = ref.watch(assetCategoryRepositoryProvider);
  return AssetCategoryListController(repository);
});

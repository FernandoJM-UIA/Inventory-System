import '../../domain/entities/asset_category.dart';
import '../../domain/repositories/asset_category_repository.dart';

// Datasource (InMemory for MVP)
abstract class AssetCategoryDatasource {
  Future<List<AssetCategory>> getCategories();
  Future<void> saveCategory(AssetCategory category);
  Future<void> deleteCategory(String id);
}

class AssetCategoryInMemoryDatasource implements AssetCategoryDatasource {
  final List<AssetCategory> _categories = [
    const AssetCategory(id: '1', name: 'IT Equipment', description: 'Computers, Servers, Laptops'),
    const AssetCategory(id: '2', name: 'Furniture', description: 'Desks, Chairs, Tables'),
    const AssetCategory(id: '3', name: 'Vehicles', description: 'Cars, Trucks, Forklifts'),
  ];

  @override
  Future<List<AssetCategory>> getCategories() async {
    await Future.delayed(const Duration(milliseconds: 500)); // Simulate delay
    return List.from(_categories);
  }

  @override
  Future<void> saveCategory(AssetCategory category) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _categories.indexWhere((c) => c.id == category.id);
    if (index >= 0) {
      _categories[index] = category;
    } else {
      _categories.add(category);
    }
  }

  @override
  Future<void> deleteCategory(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _categories.removeWhere((c) => c.id == id);
  }
}

// Repository Implementation
class AssetCategoryRepositoryImpl implements AssetCategoryRepository {
  final AssetCategoryDatasource _datasource;

  AssetCategoryRepositoryImpl(this._datasource);

  @override
  Future<List<AssetCategory>> getCategories() => _datasource.getCategories();

  @override
  Future<AssetCategory?> getCategoryById(String id) async {
    final categories = await _datasource.getCategories();
    try {
      return categories.firstWhere((c) => c.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> createCategory(AssetCategory category) => _datasource.saveCategory(category);

  @override
  Future<void> updateCategory(AssetCategory category) => _datasource.saveCategory(category);

  @override
  Future<void> deleteCategory(String id) => _datasource.deleteCategory(id);
}

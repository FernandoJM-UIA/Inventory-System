import '../models/master_data_model.dart';
import '../../domain/entities/master_data.dart';

abstract class MasterDataDataSource {
  Future<List<MasterDataModel>> getByType(MasterDataType type);
  Future<void> add(MasterDataModel item);
  Future<void> update(MasterDataModel item);
  Future<void> delete(String id);
}

class MasterDataMockDataSource implements MasterDataDataSource {
  final List<MasterDataModel> _items = [
    const MasterDataModel(id: '1', type: MasterDataType.department, name: 'Engineering', description: 'Tech team'),
    const MasterDataModel(id: '2', type: MasterDataType.department, name: 'HR', description: 'Human Resources'),
    const MasterDataModel(id: '3', type: MasterDataType.building, name: 'Headquarters', description: 'Main Office'),
    const MasterDataModel(id: '4', type: MasterDataType.section, name: 'Mobile Dev', description: 'Flutter Team'),
  ];

  @override
  Future<List<MasterDataModel>> getByType(MasterDataType type) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _items.where((i) => i.type == type && i.isActive).toList();
  }

  @override
  Future<void> add(MasterDataModel item) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _items.add(item);
  }

  @override
  Future<void> update(MasterDataModel item) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _items.indexWhere((i) => i.id == item.id);
    if (index != -1) {
      _items[index] = item;
    }
  }

  @override
  Future<void> delete(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _items.indexWhere((i) => i.id == id);
    if (index != -1) {
      // Soft delete
      final item = _items[index];
      _items[index] = MasterDataModel(
        id: item.id,
        type: item.type,
        name: item.name,
        description: item.description,
        isActive: false,
      );
    }
  }
}

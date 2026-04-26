
import '../models/building_model.dart';

abstract class BuildingDataSource {
  Future<List<BuildingModel>> getBuildings();
  Future<BuildingModel?> getBuildingById(String id);
  Future<void> createBuilding(BuildingModel building);
  Future<void> updateBuilding(BuildingModel building);
  Future<void> deleteBuilding(String id);
}

class BuildingInMemoryDataSource implements BuildingDataSource {
  final List<BuildingModel> _buildings = [
    const BuildingModel(id: 'bld-1', name: 'Main HQ', address: '123 Tech Blvd'),
    const BuildingModel(id: 'bld-2', name: 'Warehouse A', address: '456 Storage Ln'),
    const BuildingModel(id: 'bld-3', name: 'Research Center', address: '789 Science Ct'),
  ];

  @override
  Future<List<BuildingModel>> getBuildings() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return List.from(_buildings);
  }

  @override
  Future<BuildingModel?> getBuildingById(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _buildings.where((b) => b.id == id).firstOrNull;
  }

  @override
  Future<void> createBuilding(BuildingModel building) async {
     await Future.delayed(const Duration(milliseconds: 500));
     _buildings.add(building);
  }

  @override
  Future<void> updateBuilding(BuildingModel building) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _buildings.indexWhere((b) => b.id == building.id);
    if (index >= 0) {
      _buildings[index] = building;
    } else {
      throw Exception('Building not found');
    }
  }

  @override
  Future<void> deleteBuilding(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _buildings.removeWhere((b) => b.id == id);
  }
}

import '../../domain/entities/building.dart';
import '../../domain/repositories/building_repository.dart';
import '../datasources/building_datasource.dart';
import '../models/building_model.dart';

class BuildingRepositoryImpl implements BuildingRepository {
  final BuildingDataSource dataSource;

  BuildingRepositoryImpl(this.dataSource);

  @override
  Future<List<Building>> getBuildings() async {
    return await dataSource.getBuildings();
  }

  @override
  Future<Building?> getBuildingById(String id) async {
    return await dataSource.getBuildingById(id);
  }

  @override
  Future<void> createBuilding(Building building) async {
    final model = BuildingModel.fromEntity(building);
    await dataSource.createBuilding(model);
  }

  @override
  Future<void> updateBuilding(Building building) async {
    final model = BuildingModel.fromEntity(building);
    await dataSource.updateBuilding(model);
  }

  @override
  Future<void> deleteBuilding(String id) async {
    await dataSource.deleteBuilding(id);
  }
}

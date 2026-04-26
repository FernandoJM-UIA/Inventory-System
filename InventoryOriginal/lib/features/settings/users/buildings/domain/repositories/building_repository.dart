import '../entities/building.dart';

abstract class BuildingRepository {
  Future<List<Building>> getBuildings();
  Future<Building?> getBuildingById(String id);
  Future<void> createBuilding(Building building);
  Future<void> updateBuilding(Building building);
  Future<void> deleteBuilding(String id);
}

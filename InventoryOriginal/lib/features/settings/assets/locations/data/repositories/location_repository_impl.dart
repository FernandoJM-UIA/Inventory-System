import '../../domain/entities/location.dart';
import '../../domain/repositories/location_repository.dart';
import '../datasources/location_datasource.dart';
import '../models/location_model.dart';

class LocationRepositoryImpl implements LocationRepository {
  final LocationDatasource datasource;

  LocationRepositoryImpl(this.datasource);

  @override
  Future<List<Location>> getLocations({bool onlyActive = false}) async {
    final models = await datasource.getLocations();
    if (onlyActive) {
      return models.where((l) => l.isActive).toList();
    }
    return models;
  }

  @override
  Future<Location?> getLocationById(String id) async {
    return await datasource.getLocationById(id);
  }

  @override
  Future<void> createLocation(Location location) async {
    await datasource.createLocation(LocationModel.fromEntity(location));
  }

  @override
  Future<void> updateLocation(Location location) async {
    await datasource.updateLocation(LocationModel.fromEntity(location));
  }

  @override
  Future<void> deleteLocation(String id) async {
    await datasource.deleteLocation(id);
  }
}

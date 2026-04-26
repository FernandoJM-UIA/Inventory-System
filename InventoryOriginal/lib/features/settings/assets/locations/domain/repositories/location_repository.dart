import '../entities/location.dart';

abstract class LocationRepository {
  Future<List<Location>> getLocations({bool onlyActive = false});
  Future<Location?> getLocationById(String id);
  Future<void> createLocation(Location location);
  Future<void> updateLocation(Location location);
  Future<void> deleteLocation(String id);
}

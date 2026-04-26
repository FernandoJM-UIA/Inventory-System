import '../models/location_model.dart';

abstract class LocationDatasource {
  Future<List<LocationModel>> getLocations();
  Future<LocationModel?> getLocationById(String id);
  Future<void> createLocation(LocationModel location);
  Future<void> updateLocation(LocationModel location);
  Future<void> deleteLocation(String id);
}

class LocationInMemoryDatasource implements LocationDatasource {
  final List<LocationModel> _locations = [
    const LocationModel(id: '1', name: 'Main Warehouse', address: '123 Industrial Park', isActive: true),
    const LocationModel(id: '2', name: 'Downtown Branch', address: '456 Market St', isActive: true),
    const LocationModel(id: '3', name: 'HQ Office', address: '789 Corp Blvd', isActive: true),
  ];

  @override
  Future<List<LocationModel>> getLocations() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.from(_locations);
  }

  @override
  Future<LocationModel?> getLocationById(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _locations.firstWhere((l) => l.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> createLocation(LocationModel location) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _locations.add(location);
  }

  @override
  Future<void> updateLocation(LocationModel location) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _locations.indexWhere((l) => l.id == location.id);
    if (index != -1) {
      _locations[index] = location;
    }
  }

  @override
  Future<void> deleteLocation(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _locations.removeWhere((l) => l.id == id);
  }
}

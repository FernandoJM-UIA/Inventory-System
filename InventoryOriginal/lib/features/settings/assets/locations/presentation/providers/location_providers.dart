import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/settings/assets/locations/domain/entities/location.dart';
import 'package:inventory_ibero/features/settings/assets/locations/domain/repositories/location_repository.dart';
import 'package:inventory_ibero/features/settings/assets/locations/data/datasources/location_datasource.dart';
import 'package:inventory_ibero/features/settings/assets/locations/data/repositories/location_repository_impl.dart';
import 'package:inventory_ibero/core/providers/network_providers.dart';
import 'package:inventory_ibero/features/settings/assets/locations/data/datasources/location_api_datasource.dart';

// Datasource Provider
final locationDatasourceProvider = Provider<LocationDatasource>((ref) {
  return LocationApiDataSource(ref.watch(apiClientProvider));
});

// Repository Provider
final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  final datasource = ref.watch(locationDatasourceProvider);
  return LocationRepositoryImpl(datasource);
});

// Location List Controller (StateNotifier)
class LocationListController extends StateNotifier<AsyncValue<List<Location>>> {
  final LocationRepository _repository;

  LocationListController(this._repository) : super(const AsyncValue.loading()) {
    loadLocations();
  }

  Future<void> loadLocations() async {
    try {
      state = const AsyncValue.loading();
      final locations = await _repository.getLocations();
      state = AsyncValue.data(locations);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addLocation(String name, String address) async {
    try {
      final newLocation = Location(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        address: address,
        isActive: true,
      );
      await _repository.createLocation(newLocation);
      await loadLocations();
    } catch (e) {
      await loadLocations();
      rethrow;
    }
  }

  Future<void> updateLocation(Location location) async {
    try {
      await _repository.updateLocation(location);
      await loadLocations();
    } catch (e) {
      await loadLocations();
      rethrow;
    }
  }

  Future<void> deleteLocation(String id) async {
    try {
      await _repository.deleteLocation(id);
      await loadLocations();
    } catch (e) {
      await loadLocations();
      rethrow;
    }
  }
}

// Controller Provider
final locationListControllerProvider = StateNotifierProvider.autoDispose<LocationListController, AsyncValue<List<Location>>>((ref) {
  final repository = ref.watch(locationRepositoryProvider);
  return LocationListController(repository);
});

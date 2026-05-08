import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/building.dart';
import '../../domain/repositories/building_repository.dart';
import '../../data/datasources/building_datasource.dart';
import '../../data/repositories/building_repository_impl.dart';

import '../../../../../../core/providers/network_providers.dart';
import '../../data/datasources/building_api_datasource.dart';

final buildingDataSourceProvider = Provider<BuildingDataSource>((ref) {
  return BuildingApiDataSource(ref.watch(apiClientProvider));
});

final buildingRepositoryProvider = Provider<BuildingRepository>((ref) {
  return BuildingRepositoryImpl(ref.watch(buildingDataSourceProvider));
});

final buildingListControllerProvider = StateNotifierProvider<BuildingListController, AsyncValue<List<Building>>>((ref) {
  return BuildingListController(ref.watch(buildingRepositoryProvider));
});

class BuildingListController extends StateNotifier<AsyncValue<List<Building>>> {
  final BuildingRepository _repository;

  BuildingListController(this._repository) : super(const AsyncValue.loading()) {
    loadBuildings();
  }

  Future<void> loadBuildings() async {
    state = const AsyncValue.loading();
    try {
      final buildings = await _repository.getBuildings();
      state = AsyncValue.data(buildings);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> createBuilding(Building building) async {
    try {
      await _repository.createBuilding(building);
      await loadBuildings();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> updateBuilding(Building building) async {
    try {
      await _repository.updateBuilding(building);
      await loadBuildings();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteBuilding(String id) async {
    try {
      await _repository.deleteBuilding(id);
      await loadBuildings();
    } catch (e) {
      rethrow;
    }
  }
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/settings/assets/units/domain/entities/unit_of_measure.dart';
import 'package:inventory_ibero/features/settings/assets/units/domain/repositories/unit_repository.dart';
import 'package:inventory_ibero/features/settings/assets/units/data/datasources/unit_datasource.dart';
import 'package:inventory_ibero/features/settings/assets/units/data/repositories/unit_repository_impl.dart';
import 'package:inventory_ibero/core/providers/network_providers.dart';
import 'package:inventory_ibero/features/settings/assets/units/data/datasources/unit_api_datasource.dart';

// Datasource Provider
final unitDatasourceProvider = Provider<UnitDatasource>((ref) {
  return UnitApiDataSource(ref.watch(apiClientProvider));
});

// Repository Provider
final unitRepositoryProvider = Provider<UnitRepository>((ref) {
  final datasource = ref.watch(unitDatasourceProvider);
  return UnitRepositoryImpl(datasource);
});

// Unit List Controller (StateNotifier)
class UnitListController extends StateNotifier<AsyncValue<List<UnitOfMeasure>>> {
  final UnitRepository _repository;

  UnitListController(this._repository) : super(const AsyncValue.loading()) {
    loadUnits();
  }

  Future<void> loadUnits() async {
    try {
      state = const AsyncValue.loading();
      final units = await _repository.getUnits();
      state = AsyncValue.data(units);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> addUnit(String name, String abbreviation) async {
    try {
      final newUnit = UnitOfMeasure(
        id: DateTime.now().millisecondsSinceEpoch.toString(), // Simple ID gen
        name: name,
        abbreviation: abbreviation,
        isActive: true,
      );
      await _repository.createUnit(newUnit);
      await loadUnits();
    } catch (e) {
      // Handle error (maybe expose via state or separate error provider)
      // For now, reload to consistent state
      await loadUnits();
      rethrow;
    }
  }

  Future<void> updateUnit(UnitOfMeasure unit) async {
    try {
      await _repository.updateUnit(unit);
      await loadUnits();
    } catch (e) {
      await loadUnits();
      rethrow;
    }
  }

  Future<void> deleteUnit(String id) async {
     try {
      await _repository.deleteUnit(id);
      await loadUnits();
    } catch (e) {
      await loadUnits();
      rethrow;
    }
  }
}

// Controller Provider
final unitListControllerProvider = StateNotifierProvider.autoDispose<UnitListController, AsyncValue<List<UnitOfMeasure>>>((ref) {
  final repository = ref.watch(unitRepositoryProvider);
  return UnitListController(repository);
});

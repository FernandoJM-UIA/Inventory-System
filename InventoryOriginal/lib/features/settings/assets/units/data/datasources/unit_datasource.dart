import '../models/unit_of_measure_model.dart';

abstract class UnitDatasource {
  Future<List<UnitOfMeasureModel>> getUnits();
  Future<UnitOfMeasureModel?> getUnitById(String id);
  Future<void> createUnit(UnitOfMeasureModel unit);
  Future<void> updateUnit(UnitOfMeasureModel unit);
  Future<void> deleteUnit(String id);
}

class UnitInMemoryDatasource implements UnitDatasource {
  final List<UnitOfMeasureModel> _units = [
    const UnitOfMeasureModel(id: '1', name: 'Piece', abbreviation: 'pc', isActive: true),
    const UnitOfMeasureModel(id: '2', name: 'Box', abbreviation: 'box', isActive: true),
    const UnitOfMeasureModel(id: '3', name: 'Kilogram', abbreviation: 'kg', isActive: true),
    const UnitOfMeasureModel(id: '4', name: 'Liter', abbreviation: 'l', isActive: true),
    const UnitOfMeasureModel(id: '5', name: 'Set', abbreviation: 'set', isActive: true),
  ];

  @override
  Future<List<UnitOfMeasureModel>> getUnits() async {
    await Future.delayed(const Duration(milliseconds: 300)); // Simulate latency
    return List.from(_units);
  }

  @override
  Future<UnitOfMeasureModel?> getUnitById(String id) async {
    await Future.delayed(const Duration(milliseconds: 100));
    try {
      return _units.firstWhere((u) => u.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> createUnit(UnitOfMeasureModel unit) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _units.add(unit);
  }

  @override
  Future<void> updateUnit(UnitOfMeasureModel unit) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final index = _units.indexWhere((u) => u.id == unit.id);
    if (index != -1) {
      _units[index] = unit;
    }
  }

  @override
  Future<void> deleteUnit(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
     // For soft delete, we would just update. For now, let's assume hard delete or filter logic in repo.
     // But following the "isActive" pattern, we should probably toggle.
     // However, the interface says delete. Let's do a hard delete from the list for this in-memory mock 
     // to keep it simple, or toggle active if the entity supports it.
     // The Entity has isActive. Let's toggle it inside the repo, or here?
     // Typically delete is delete.
    _units.removeWhere((u) => u.id == id);
  }
}

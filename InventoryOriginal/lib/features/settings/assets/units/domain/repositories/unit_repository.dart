import '../entities/unit_of_measure.dart';

abstract class UnitRepository {
  Future<List<UnitOfMeasure>> getUnits({bool onlyActive = false});
  Future<UnitOfMeasure?> getUnitById(String id);
  Future<void> createUnit(UnitOfMeasure unit);
  Future<void> updateUnit(UnitOfMeasure unit);
  Future<void> deleteUnit(String id); // Soft delete or Hard delete depending on requirements
}

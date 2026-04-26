import '../../domain/entities/unit_of_measure.dart';
import '../../domain/repositories/unit_repository.dart';
import '../datasources/unit_datasource.dart';
import '../models/unit_of_measure_model.dart';

class UnitRepositoryImpl implements UnitRepository {
  final UnitDatasource datasource;

  UnitRepositoryImpl(this.datasource);

  @override
  Future<List<UnitOfMeasure>> getUnits({bool onlyActive = false}) async {
    final models = await datasource.getUnits();
    if (onlyActive) {
      return models.where((u) => u.isActive).toList();
    }
    return models;
  }

  @override
  Future<UnitOfMeasure?> getUnitById(String id) async {
    return await datasource.getUnitById(id);
  }

  @override
  Future<void> createUnit(UnitOfMeasure unit) async {
    await datasource.createUnit(UnitOfMeasureModel.fromEntity(unit));
  }

  @override
  Future<void> updateUnit(UnitOfMeasure unit) async {
    await datasource.updateUnit(UnitOfMeasureModel.fromEntity(unit));
  }

  @override
  Future<void> deleteUnit(String id) async {
    await datasource.deleteUnit(id);
  }
}

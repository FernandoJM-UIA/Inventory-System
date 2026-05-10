import 'package:inventory_ibero/core/network/api_client.dart';
import '../datasources/unit_datasource.dart';
import '../models/unit_of_measure_model.dart';

class UnitApiDataSource implements UnitDatasource {
  final ApiClient apiClient;

  UnitApiDataSource(this.apiClient);

  @override
  Future<List<UnitOfMeasureModel>> getUnits() async {
    final response = await apiClient.dio.get('/units');
    final data = response.data['data'] as List;
    return data.map((json) => UnitOfMeasureModel.fromJson(json)).toList();
  }

  @override
  Future<UnitOfMeasureModel?> getUnitById(String id) async {
    final response = await apiClient.dio.get('/units/$id');
    return UnitOfMeasureModel.fromJson(response.data['data']);
  }

  @override
  Future<void> createUnit(UnitOfMeasureModel unit) async {
    await apiClient.dio.post('/units', data: {
      'name': unit.name,
      'abbreviation': unit.abbreviation,
    });
  }

  @override
  Future<void> updateUnit(UnitOfMeasureModel unit) async {
    await apiClient.dio.put('/units/${unit.id}', data: {
      'name': unit.name,
      'abbreviation': unit.abbreviation,
    });
  }

  @override
  Future<void> deleteUnit(String id) async {
    await apiClient.dio.delete('/units/$id');
  }
}

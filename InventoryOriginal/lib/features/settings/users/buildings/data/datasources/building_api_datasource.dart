import '../../../../../../../core/network/api_client.dart';
import '../datasources/building_datasource.dart';
import '../models/building_model.dart';

class BuildingApiDataSource implements BuildingDataSource {
  final ApiClient apiClient;

  BuildingApiDataSource(this.apiClient);

  @override
  Future<List<BuildingModel>> getBuildings() async {
    final response = await apiClient.dio.get('/buildings');
    final data = response.data['data'] as List;
    return data.map((json) => BuildingModel.fromJson(json)).toList();
  }

  @override
  Future<BuildingModel?> getBuildingById(String id) async {
    final response = await apiClient.dio.get('/buildings/$id');
    return BuildingModel.fromJson(response.data['data']);
  }

  @override
  Future<void> createBuilding(BuildingModel building) async {
    await apiClient.dio.post('/buildings', data: {
      'id': building.id,
      'name': building.name,
    });
  }

  @override
  Future<void> updateBuilding(BuildingModel building) async {
    await apiClient.dio.put('/buildings/${building.id}', data: {
      'name': building.name,
    });
  }

  @override
  Future<void> deleteBuilding(String id) async {
    await apiClient.dio.delete('/buildings/$id');
  }
}

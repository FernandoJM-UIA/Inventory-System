import 'package:inventory_ibero/core/network/api_client.dart';
import '../datasources/location_datasource.dart';
import '../models/location_model.dart';

class LocationApiDataSource implements LocationDatasource {
  final ApiClient apiClient;

  LocationApiDataSource(this.apiClient);

  @override
  Future<List<LocationModel>> getLocations() async {
    final response = await apiClient.dio.get('/locations');
    final data = response.data['data'] as List;
    return data.map((json) => LocationModel.fromJson(json)).toList();
  }

  @override
  Future<LocationModel?> getLocationById(String id) async {
    final response = await apiClient.dio.get('/locations/$id');
    return LocationModel.fromJson(response.data['data']);
  }

  @override
  Future<void> createLocation(LocationModel location) async {
    await apiClient.dio.post('/locations', data: {
      'id': location.id,
      'name': location.name,
      'isActive': location.isActive,
    });
  }

  @override
  Future<void> updateLocation(LocationModel location) async {
    await apiClient.dio.put('/locations/${location.id}', data: {
      'name': location.name,
      'isActive': location.isActive,
    });
  }

  @override
  Future<void> deleteLocation(String id) async {
    await apiClient.dio.delete('/locations/$id');
  }
}

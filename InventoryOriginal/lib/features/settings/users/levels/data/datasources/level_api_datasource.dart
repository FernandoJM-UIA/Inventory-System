import '../../../../../../../core/network/api_client.dart';
import '../datasources/level_datasource.dart';
import '../models/level_model.dart';

class LevelApiDataSource implements LevelDataSource {
  final ApiClient apiClient;

  LevelApiDataSource(this.apiClient);

  @override
  Future<List<LevelModel>> getLevels() async {
    final response = await apiClient.dio.get('/levels');
    final data = response.data['data'] as List;
    return data.map((json) => LevelModel.fromJson(json)).toList();
  }

  @override
  Future<LevelModel?> getLevelById(String id) async {
    final response = await apiClient.dio.get('/levels/$id');
    return LevelModel.fromJson(response.data['data']);
  }

  @override
  Future<void> createLevel(LevelModel level) async {
    await apiClient.dio.post('/levels', data: level.toJson());
  }

  @override
  Future<void> updateLevel(LevelModel level) async {
    await apiClient.dio.put('/levels/${level.id}', data: level.toJson());
  }

  @override
  Future<void> deleteLevel(String id) async {
    await apiClient.dio.delete('/levels/$id');
  }
}

import 'package:inventory_ibero/core/network/api_client.dart';
import 'section_datasource.dart';
import '../models/section_model.dart';

class SectionApiDataSource implements SectionDatasource {
  final ApiClient apiClient;

  SectionApiDataSource(this.apiClient);

  @override
  Future<List<SectionModel>> getSections() async {
    final response = await apiClient.dio.get('/sections');
    final data = response.data['data'] as List;
    return data.map((json) => SectionModel.fromJson(json)).toList();
  }

  @override
  Future<SectionModel?> getSectionById(String id) async {
    final response = await apiClient.dio.get('/sections/$id');
    return SectionModel.fromJson(response.data['data']);
  }

  @override
  Future<void> createSection(SectionModel section) async {
    await apiClient.dio.post('/sections', data: section.toJson());
  }

  @override
  Future<void> updateSection(SectionModel section) async {
    await apiClient.dio.put('/sections/${section.id}', data: section.toJson());
  }

  @override
  Future<void> deleteSection(String id) async {
    await apiClient.dio.delete('/sections/$id');
  }
}

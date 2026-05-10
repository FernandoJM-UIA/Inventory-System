import '../../../../../../../core/network/api_client.dart';
import '../datasources/department_datasource.dart';
import '../models/department_model.dart';

class DepartmentApiDataSource implements DepartmentDataSource {
  final ApiClient apiClient;

  DepartmentApiDataSource(this.apiClient);

  @override
  Future<List<DepartmentModel>> getDepartments() async {
    final response = await apiClient.dio.get('/departments');
    final data = response.data['data'] as List;
    return data.map((json) => DepartmentModel.fromJson(json)).toList();
  }

  @override
  Future<DepartmentModel?> getDepartmentById(String id) async {
    final response = await apiClient.dio.get('/departments/$id');
    return DepartmentModel.fromJson(response.data['data']);
  }

  @override
  Future<void> createDepartment(DepartmentModel department) async {
    await apiClient.dio.post('/departments', data: {
      'id': department.id,
      'name': department.name,
    });
  }

  @override
  Future<void> updateDepartment(DepartmentModel department) async {
    await apiClient.dio.put('/departments/${department.id}', data: {
      'name': department.name,
    });
  }

  @override
  Future<void> deleteDepartment(String id) async {
    await apiClient.dio.delete('/departments/$id');
  }
}

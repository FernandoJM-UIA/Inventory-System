import '../../../../../core/network/api_client.dart';
import '../../domain/entities/role_permission.dart';
import '../../domain/entities/user_override.dart';

class RoleRemoteDataSource {
  final ApiClient apiClient;

  RoleRemoteDataSource(this.apiClient);

  Future<List<RoleSummary>> getRoles() async {
    final response = await apiClient.dio.get('/roles');
    final List data = response.data['data'];
    return data.map((json) => RoleSummary.fromJson(json)).toList();
  }

  Future<RoleDetail> getRoleById(String id) async {
    final response = await apiClient.dio.get('/roles/$id');
    return RoleDetail.fromJson(response.data['data']);
  }

  Future<List<Permission>> getAllPermissions() async {
    final response = await apiClient.dio.get('/permissions');
    final List data = response.data['data'];
    return data.map((json) => Permission.fromJson(json)).toList();
  }

  Future<RoleSummary> createRole(String name, List<String> permissions) async {
    final response = await apiClient.dio.post('/roles', data: {
      'name': name,
      'permissions': permissions,
    });
    return RoleSummary.fromJson(response.data['data']);
  }

  Future<RoleSummary> updateRole(String id, {String? name, List<String>? permissions}) async {
    final Map<String, dynamic> data = {};
    if (name != null) data['name'] = name;
    if (permissions != null) data['permissions'] = permissions;

    final response = await apiClient.dio.put('/roles/$id', data: data);
    return RoleSummary.fromJson(response.data['data']);
  }

  Future<void> deleteRole(String id) async {
    await apiClient.dio.delete('/roles/$id');
  }

  Future<UserPermissions> getUserPermissions(String userId) async {
    final response = await apiClient.dio.get('/users/$userId/permissions');
    return UserPermissions.fromJson(response.data['data']);
  }
}

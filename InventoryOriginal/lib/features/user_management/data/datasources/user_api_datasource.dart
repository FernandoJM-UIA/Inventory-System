import 'package:inventory_ibero/core/network/api_client.dart';
import 'package:inventory_ibero/core/network/api_response_handler.dart';
import 'package:inventory_ibero/features/auth/data/models/user_model.dart';
import 'user_datasource.dart';

class UserApiDataSource implements UserDataSource {
  final ApiClient _apiClient;

  UserApiDataSource(this._apiClient);

  @override
  Future<List<UserModel>> getUsers({String? departmentId, String? searchQuery}) async {
    final response = await _apiClient.dio.get('/users', queryParameters: {
      if (departmentId != null) 'department_id': departmentId,
      if (searchQuery != null && searchQuery.isNotEmpty) 'search': searchQuery,
    });

    final unwrapped = ApiResponseHandler.unwrap(response.data);
    List items = [];
    if (unwrapped is Map && unwrapped.containsKey('data') && unwrapped['data'] is List) {
      items = unwrapped['data'];
    } else if (unwrapped is List) {
      items = unwrapped;
    }

    return items.map((json) {
      final fullName = json['full_name'] as String? ?? '';
      final parts = fullName.split(' ');
      final firstName = json['first_name'] ?? (parts.isNotEmpty ? parts.first : 'Unknown');
      final lastName = json['last_name'] ?? (parts.length > 1 ? parts.skip(1).join(' ') : '');

      final mappedJson = Map<String, dynamic>.from(json);
      mappedJson['firstName'] = firstName;
      mappedJson['lastName'] = lastName;
      mappedJson['photoUrl'] = json['profile_image_url'];
      mappedJson['employeeNumber'] = json['employee_number'];
      mappedJson['departmentId'] = json['department_id'];
      mappedJson['buildingId'] = json['building_id'];
      mappedJson['levelId'] = json['level_id'];
      mappedJson['isActive'] = json['is_active'];
      
      return UserModel.fromJson(mappedJson);
    }).toList();
  }

  @override
  Future<void> createUser(UserModel user) async {
    await _apiClient.dio.post('/users', data: user.toJson());
  }

  @override
  Future<void> updateUser(UserModel user) async {
    await _apiClient.dio.put('/users/${user.id}', data: user.toJson());
  }

  @override
  Future<void> deleteUser(String id) async {
    await _apiClient.dio.delete('/users/$id');
  }

  @override
  Future<void> deleteUsers(List<String> ids) async {
    await _apiClient.dio.post('/users/bulk-delete', data: {'ids': ids});
  }

  @override
  Future<UserModel?> getUserById(String id) async {
    try {
      final response = await _apiClient.dio.get('/users/$id');
      final unwrapped = ApiResponseHandler.unwrap(response.data);
      
      final fullName = unwrapped['full_name'] as String? ?? '';
      final parts = fullName.split(' ');
      final firstName = unwrapped['first_name'] ?? (parts.isNotEmpty ? parts.first : 'Unknown');
      final lastName = unwrapped['last_name'] ?? (parts.length > 1 ? parts.skip(1).join(' ') : '');

      final mappedJson = Map<String, dynamic>.from(unwrapped);
      mappedJson['firstName'] = firstName;
      mappedJson['lastName'] = lastName;
      mappedJson['photoUrl'] = unwrapped['profile_image_url'];
      mappedJson['employeeNumber'] = unwrapped['employee_number'];
      mappedJson['departmentId'] = unwrapped['department_id'];
      mappedJson['buildingId'] = unwrapped['building_id'];
      mappedJson['levelId'] = unwrapped['level_id'];
      mappedJson['isActive'] = unwrapped['is_active'];
      
      return UserModel.fromJson(mappedJson);
    } catch (e) {
      return null;
    }
  }
}

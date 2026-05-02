import 'dart:developer' as dev;
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response_handler.dart';
import '../../../../features/auth/data/models/user_model.dart';
import 'user_datasource.dart';

class UserApiDataSource implements UserDataSource {
  final ApiClient _apiClient;

  UserApiDataSource(this._apiClient);

  @override
  Future<List<UserModel>> getUsers({String? departmentId, String? searchQuery}) async {
    final response = await _apiClient.dio.get(
      '/users',
      queryParameters: {
        if (departmentId != null && departmentId.isNotEmpty) 'department_id': departmentId,
        if (searchQuery != null && searchQuery.isNotEmpty) 'search': searchQuery,
      },
    );

    dev.log('API CALL → /users?search=${searchQuery ?? ''}&department_id=${departmentId ?? ''}');

    final unwrapped = ApiResponseHandler.unwrap(response.data);
    
    List items;
    if (unwrapped is Map && unwrapped.containsKey('data') && unwrapped['data'] is List) {
      items = unwrapped['data'];
    } else if (unwrapped is List) {
      items = unwrapped;
    } else {
      items = [];
      dev.log('UserApiDataSource: Unexpected data structure received: $unwrapped');
    }

    try {
      return items.map((json) => UserModel.fromJson(json)).toList();
    } catch (e) {
      dev.log('UserApiDataSource: Batch parsing failed: $e');
      rethrow;
    }
  }

  @override
  Future<void> createUser(UserModel user) async {
    throw UnimplementedError('UserApiDataSource.createUser not implemented yet');
  }

  @override
  Future<void> updateUser(UserModel user) async {
    throw UnimplementedError('UserApiDataSource.updateUser not implemented yet');
  }

  @override
  Future<void> deleteUser(String id) async {
    throw UnimplementedError('UserApiDataSource.deleteUser not implemented yet');
  }

  @override
  Future<void> deleteUsers(List<String> ids) async {
    throw UnimplementedError('UserApiDataSource.deleteUsers not implemented yet');
  }

  @override
  Future<UserModel?> getUserById(String id) async {
    try {
      final response = await _apiClient.dio.get('/users/$id');
      final unwrapped = ApiResponseHandler.unwrap(response.data);
      return UserModel.fromJson(unwrapped);
    } catch (e) {
      dev.log('UserApiDataSource: Failed to get user by id: $e');
      return null;
    }
  }
}

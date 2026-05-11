import 'package:dio/dio.dart';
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

    return items.map((json) => UserModel.fromJson(json as Map<String, dynamic>)).toList();
  }

  @override
  Future<void> createUser(UserModel user) async {
    if (user.isLocalPhoto) {
      final data = user.toRequestJson();
      final filename = user.photoUrl!.split('/').last;
      
      final formData = FormData.fromMap({
        ...data,
        'image': await MultipartFile.fromFile(
          user.photoUrl!,
          filename: filename.contains('.') ? filename : '$filename.jpg',
        ),
      });

      await _apiClient.dio.post('/users', data: formData);
    } else {
      await _apiClient.dio.post('/users', data: user.toRequestJson());
    }
  }

  @override
  Future<void> updateUser(UserModel user) async {
    if (user.isLocalPhoto) {
      final data = user.toRequestJson();
      final filename = user.photoUrl!.split('/').last;

      final formData = FormData.fromMap({
        ...data,
        '_method': 'PUT', // Spoofing for Laravel multipart PUT
        'image': await MultipartFile.fromFile(
          user.photoUrl!,
          filename: filename.contains('.') ? filename : '$filename.jpg',
        ),
      });

      // NOTE: We MUST use POST when sending FormData with _method=PUT
      await _apiClient.dio.post('/users/${user.id}', data: formData);
    } else {
      await _apiClient.dio.put('/users/${user.id}', data: user.toRequestJson());
    }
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
      return UserModel.fromJson(unwrapped as Map<String, dynamic>);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<UserModel> uploadImage(String userId, String filePath) async {
    String filename = filePath.split('/').last;
    if (!filename.contains('.')) {
      filename += '.jpg';
    }

    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(filePath, filename: filename),
    });

    final response = await _apiClient.dio.post(
      '/users/$userId/image',
      data: formData,
    );
    final unwrapped = ApiResponseHandler.unwrap(response.data);
    return UserModel.fromJson(unwrapped as Map<String, dynamic>);
  }
}

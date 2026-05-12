import 'auth_mock_datasource.dart';
import '../models/user_model.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response_handler.dart';

class AuthApiDataSource implements AuthDataSource {
  final ApiClient _apiClient;

  AuthApiDataSource(this._apiClient);

  @override
  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _apiClient.dio.post(
      '/login',
      data: {
        'email': email,
        'password': password,
      },
    );

    return ApiResponseHandler.unwrap(response.data);
  }

  @override
  Future<UserModel> getCurrentUser() async {
    final response = await _apiClient.dio.get('/auth/me');
    final data = ApiResponseHandler.unwrap(response.data);
    
    // We now use the hardened UserModel.fromJson which handles 
    // the backend response structure directly.
    return UserModel.fromJson(data);
  }

  @override
  Future<void> logout() async {
    final response = await _apiClient.dio.post('/auth/logout');
    ApiResponseHandler.unwrap(response.data);
  }

  /// Helper to extract token from login response
  String extractToken(Map<String, dynamic> loginData) {
    return loginData['token'];
  }
}

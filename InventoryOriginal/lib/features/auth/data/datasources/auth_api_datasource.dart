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
    // data contains full user with effective_permissions
    // Map backend keys to Flutter model keys if they differ
    return UserModel.fromJson(_mapBackendUserToFrontend(data));
  }

  @override
  Future<void> logout() async {
    final response = await _apiClient.dio.post('/auth/logout');
    ApiResponseHandler.unwrap(response.data);
  }

  /// Helper to map Laravel resource keys to our Flutter model keys
  Map<String, dynamic> _mapBackendUserToFrontend(Map<String, dynamic> json) {
    final rolesList = json['roles'];
    List rolesMapped = [];
    if (rolesList is List) {
      rolesMapped = rolesList.map((r) => {
        'id': r['id']?.toString() ?? '',
        'name': r['name']?.toString() ?? '',
      }).toList();
    }

    return {
      'id': json['id']?.toString() ?? '',
      'email': json['email']?.toString() ?? '',
      'firstName': json['first_name'] ?? '',
      'lastName': json['last_name'] ?? '',
      'role': _extractPrimaryRole(rolesList),
      'allRoles': rolesMapped,
      'employeeNumber': json['employee_number']?.toString(),
      'photoUrl': json['profile_image_url'],
      'departmentId': json['department_id']?.toString(),
      'buildingId': json['building_id']?.toString(),
      'levelId': json['level_id']?.toString(),
      'isActive': json['is_active'] ?? true,
      'effectivePermissions': json['effective_permissions'] ?? [],
    };
  }

  /// Extracts the primary role name from the backend roles list
  String _extractPrimaryRole(dynamic rolesData) {
    if (rolesData is List && rolesData.isNotEmpty) {
      // Prioritize admin, then supervisor, then others
      final roleNames = rolesData
          .map((r) => r['name']?.toString().toLowerCase() ?? '')
          .toList();

      if (roleNames.contains('admin')) return 'admin';
      if (roleNames.contains('supervisor')) return 'supervisor';
      if (roleNames.contains('auditor')) return 'auditor';
      if (roleNames.contains('employee')) return 'employee';
      if (roleNames.contains('guest')) return 'guest';
    }
    return 'employee';
  }

  /// Helper to extract token from login response if needed by the caller 
  /// (Actually we handle it in Repository)
  String extractToken(Map<String, dynamic> loginData) {
    return loginData['token'];
  }
}

import 'package:inventory_ibero/features/auth/data/models/user_model.dart';
import 'package:inventory_ibero/core/network/exceptions/api_exception.dart';
import 'package:inventory_ibero/features/auth/domain/entities/user.dart';
import 'package:inventory_ibero/features/auth/domain/repositories/auth_repository.dart';
import 'package:inventory_ibero/features/auth/data/datasources/auth_mock_datasource.dart';
import '../../../../core/storage/token_storage.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthDataSource _dataSource;
  final TokenStorage _tokenStorage;
  User? _currentUser;

  AuthRepositoryImpl(this._dataSource, this._tokenStorage);

  @override
  Future<User> login(String email, String password) async {
    try {
      // 1. Call /login
      final loginData = await _dataSource.login(email, password);
      
      // 2. Extract and save token
      final token = loginData['token'];
      if (token != null) {
        await _tokenStorage.saveToken(token);
      }

      // 3. Call /auth/me to get full user with permissions
      final userModel = await _dataSource.getCurrentUser();
      
      _currentUser = userModel;
      return userModel;
    } on UnauthorizedException {
      throw ApiException('Your credentials (email or password) are incorrect. Please try again.');
    } on ValidationException catch (e) {
       // Rethrow validation errors as is, controller will handle them
       rethrow;
    } catch (e) {
      throw ApiException('An unexpected error occurred during login. Check your connection.');
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _dataSource.logout();
    } catch (e) {
      // Log error but proceed to clear local data
    } finally {
      await _tokenStorage.deleteToken();
      _currentUser = null;
    }
  }

  @override
  Future<User?> getCurrentUser() async {
    if (_currentUser != null) return _currentUser;

    final token = await _tokenStorage.getToken();
    if (token == null) return null;

    try {
      final userModel = await _dataSource.getCurrentUser();
      _currentUser = userModel;
      return _currentUser;
    } catch (e) {
      // If /me fails with 401, the interceptor will handle it, or we clear it here.
      await _tokenStorage.deleteToken();
      return null;
    }
  }
}

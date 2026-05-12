import 'package:inventory_ibero/features/auth/domain/entities/user.dart';
import 'package:inventory_ibero/features/user_management/domain/repositories/user_repository.dart';
import 'package:inventory_ibero/features/user_management/data/datasources/user_datasource.dart';
import 'package:inventory_ibero/features/auth/data/models/user_model.dart';

class UserRepositoryImpl implements UserRepository {
  final UserDataSource dataSource;

  UserRepositoryImpl(this.dataSource);

  @override
  Future<List<User>> getUsers({String? departmentId, String? searchQuery}) async {
    return await dataSource.getUsers(departmentId: departmentId, searchQuery: searchQuery);
  }

  @override
  Future<void> createUser(User user) async {
    String? password;
    if (user is UserModel) {
      password = user.password;
    }
    await dataSource.createUser(UserModel.fromEntity(user, password: password));
  }

  @override
  Future<void> updateUser(User user) async {
    String? password;
    if (user is UserModel) {
      password = user.password;
    }
    await dataSource.updateUser(UserModel.fromEntity(user, password: password));
  }

  @override
  Future<void> deleteUser(String id) async {
    await dataSource.deleteUser(id);
  }

  @override
  Future<void> deleteUsers(List<String> ids) async {
    await dataSource.deleteUsers(ids);
  }

  @override
  Future<User?> getUserById(String id) async {
    final userModel = await dataSource.getUserById(id);
    return userModel?.toEntity();
  }

  @override
  Future<User> uploadImage(String userId, String filePath) async {
    return await dataSource.uploadImage(userId, filePath);
  }
}

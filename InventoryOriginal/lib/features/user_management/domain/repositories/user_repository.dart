import 'package:inventory_ibero/features/auth/domain/entities/user.dart';

abstract class UserRepository {
  Future<List<User>> getUsers({String? departmentId, String? searchQuery});
  Future<void> createUser(User user);
  Future<void> updateUser(User user);
  Future<void> deleteUser(String id); // Soft delete
  Future<void> deleteUsers(List<String> ids); // Bulk soft delete
  Future<User?> getUserById(String id);
  Future<User> uploadImage(String userId, String filePath);
}

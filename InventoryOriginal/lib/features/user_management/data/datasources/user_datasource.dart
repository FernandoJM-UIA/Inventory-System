import 'package:inventory_ibero/features/auth/data/models/user_model.dart';
import 'package:inventory_ibero/features/auth/domain/entities/user.dart';

abstract class UserDataSource {
  Future<List<UserModel>> getUsers({String? departmentId, String? searchQuery});
  Future<void> createUser(UserModel user);
  Future<void> updateUser(UserModel user);
  Future<void> deleteUser(String id);
  Future<void> deleteUsers(List<String> ids);
  Future<UserModel?> getUserById(String id);
  Future<UserModel> uploadImage(String userId, String filePath);
}

class UserMockDataSource implements UserDataSource {
  static final UserMockDataSource _instance = UserMockDataSource._internal();
  factory UserMockDataSource() => _instance;
  UserMockDataSource._internal();

  final List<UserModel> _users = [
    const UserModel(
      id: 'usr-100',
      email: 'alice@example.com',
      firstName: 'Alice',
      lastName: 'Engineer',
      role: UserRole.employee,
      departmentId: '1', // Matches MasterData mock ID '1' (Engineering)
      buildingId: '3',   // Matches MasterData mock ID '3' (Headquarters)
      isActive: true,
    ),
    const UserModel(
      id: 'usr-101',
      email: 'bob@admin.com',
      firstName: 'Bob',
      lastName: 'Manager',
      role: UserRole.admin,
      isActive: true,
    ),
  ];

  @override
  Future<List<UserModel>> getUsers({String? departmentId, String? searchQuery}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    return _users.where((u) {
      if (!u.isActive) return false;
      if (departmentId != null && u.departmentId != departmentId) return false;
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        return u.firstName.toLowerCase().contains(query) ||
            u.lastName.toLowerCase().contains(query) ||
            u.email.toLowerCase().contains(query);
      }
      return true;
    }).toList();
  }

  @override
  Future<void> createUser(UserModel user) async {
    await Future.delayed(const Duration(milliseconds: 500));
    _users.add(user);
  }

  @override
  Future<void> updateUser(UserModel user) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _users.indexWhere((u) => u.id == user.id);
    if (index != -1) {
      _users[index] = user;
    }
  }

  @override
  Future<void> deleteUser(String id) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final index = _users.indexWhere((u) => u.id == id);
    if (index != -1) {
      final user = _users[index];
      _users[index] = user.copyWith(isActive: false);
    }
  }

  @override
  Future<void> deleteUsers(List<String> ids) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final idsSet = ids.toSet();
    for (var i = 0; i < _users.length; i++) {
        if (idsSet.contains(_users[i].id)) {
            _users[i] = _users[i].copyWith(isActive: false);
        }
    }
  }

  @override
  Future<UserModel?> getUserById(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    try {
      return _users.firstWhere((u) => u.id == id && u.isActive);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserModel> uploadImage(String userId, String filePath) async {
    // No-op for mock, return existing user
    return _users.firstWhere((u) => u.id == userId);
  }
}

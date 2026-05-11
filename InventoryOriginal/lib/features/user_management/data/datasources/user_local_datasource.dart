import 'dart:convert';
import '../../../../core/services/local_storage_service.dart';
import '../../../../features/auth/data/models/user_model.dart';
import '../../../../features/auth/domain/entities/user.dart';
import 'user_datasource.dart';

class UserLocalDataSource implements UserDataSource {
  final LocalStorageService _storage;
  static const String _usersKey = 'users_data';

  UserLocalDataSource(this._storage);

  Future<void> _ensureInitialized() async {
    final usersString = await _storage.getString(_usersKey);
    if (usersString == null) {
      // Populate with mock data
      final mockUsers = [
        const UserModel(
          id: 'USER-001',
          email: 'john.doe@techcorp.com',
          firstName: 'John',
          lastName: 'Doe',
          role: UserRole.admin,
          departmentId: 'DEP-IT',
          buildingId: 'BLD-HQ',
          isActive: true,
          photoUrl: 'https://i.pravatar.cc/150?u=USER-001',
        ),
        const UserModel(
          id: 'USER-002',
          email: 'jane.smith@techcorp.com',
          firstName: 'Jane',
          lastName: 'Smith',
          role: UserRole.employee,
          departmentId: 'DEP-DES',
          buildingId: 'BLD-HQ',
          isActive: true,
          photoUrl: 'https://i.pravatar.cc/150?u=USER-002',
        ),
        const UserModel(
          id: 'USER-003',
          email: 'mike.johnson@techcorp.com',
          firstName: 'Mike',
          lastName: 'Johnson',
          role: UserRole.employee,
          departmentId: 'DEP-ENG',
          buildingId: 'BLD-LAB',
          isActive: true,
          photoUrl: 'https://i.pravatar.cc/150?u=USER-003',
        ),
        const UserModel(
          id: 'USER-004',
          email: 'sarah.wilson@techcorp.com',
          firstName: 'Sarah',
          lastName: 'Wilson',
          role: UserRole.admin,
          departmentId: 'DEP-HR',
          buildingId: 'BLD-HQ',
          isActive: true,
          photoUrl: 'https://i.pravatar.cc/150?u=USER-004',
        ),
        const UserModel(
          id: 'USER-GUEST',
          email: 'guest@techcorp.com',
          firstName: 'Guest',
          lastName: 'User',
          role: UserRole.guest,
          isActive: true,
        ),
      ];
      await _saveUsers(mockUsers);
    }
  }

  Future<void> _saveUsers(List<UserModel> users) async {
    final jsonList = users.map((u) => u.toJson()).toList();
    await _storage.saveString(_usersKey, jsonEncode(jsonList));
  }

  @override
  Future<List<UserModel>> getUsers({String? departmentId, String? searchQuery}) async {
    await _ensureInitialized();
    final usersString = await _storage.getString(_usersKey);
    if (usersString == null) return [];

    final List<dynamic> jsonList = jsonDecode(usersString);
    var users = jsonList.map((json) => UserModel.fromJson(json)).toList();

    return users.where((u) {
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
    // Actually get all raw users to append
    final usersString = await _storage.getString(_usersKey);
    List<UserModel> allUsers = [];
    if (usersString != null) {
      final List<dynamic> jsonList = jsonDecode(usersString);
      allUsers = jsonList.map((json) => UserModel.fromJson(json)).toList();
    }
    
    allUsers.add(user);
    await _saveUsers(allUsers);
  }

  @override
  Future<void> updateUser(UserModel user) async {
    final usersString = await _storage.getString(_usersKey);
    List<UserModel> allUsers = [];
    if (usersString != null) {
      final List<dynamic> jsonList = jsonDecode(usersString);
      allUsers = jsonList.map((json) => UserModel.fromJson(json)).toList();
    }

    final index = allUsers.indexWhere((u) => u.id == user.id);
    if (index != -1) {
      allUsers[index] = user;
      await _saveUsers(allUsers);
    }
  }

  @override
  Future<void> deleteUser(String id) async {
    final usersString = await _storage.getString(_usersKey);
    List<UserModel> allUsers = [];
    if (usersString != null) {
      final List<dynamic> jsonList = jsonDecode(usersString);
      allUsers = jsonList.map((json) => UserModel.fromJson(json)).toList();
    }

    final index = allUsers.indexWhere((u) => u.id == id);
    if (index != -1) {
      final user = allUsers[index];
      // Soft delete using copyWith
      allUsers[index] = user.copyWith(isActive: false);
      await _saveUsers(allUsers);
    }
  }

  @override
  Future<void> deleteUsers(List<String> ids) async {
    final usersString = await _storage.getString(_usersKey);
    List<UserModel> allUsers = [];
    if (usersString != null) {
      final List<dynamic> jsonList = jsonDecode(usersString);
      allUsers = jsonList.map((json) => UserModel.fromJson(json)).toList();
    }

    bool changed = false;
    final idsSet = ids.toSet();
    for (int i = 0; i < allUsers.length; i++) {
        if (idsSet.contains(allUsers[i].id)) {
            allUsers[i] = allUsers[i].copyWith(isActive: false);
            changed = true;
        }
    }

    if (changed) {
        await _saveUsers(allUsers);
    }
  }
  @override
  Future<UserModel?> getUserById(String id) async {
    await _ensureInitialized();
    final usersString = await _storage.getString(_usersKey);
    if (usersString == null) return null;

    final List<dynamic> jsonList = jsonDecode(usersString);
    final users = jsonList.map((json) => UserModel.fromJson(json)).toList();

    try {
      return users.firstWhere((u) => u.id == id && u.isActive);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserModel> uploadImage(String userId, String filePath) async {
    // No-op for local, return existing user
    final user = await getUserById(userId);
    if (user == null) throw Exception('User not found');
    return user;
  }
}

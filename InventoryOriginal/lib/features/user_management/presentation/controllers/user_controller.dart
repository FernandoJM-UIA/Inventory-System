import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/auth/domain/entities/user.dart';
import 'package:inventory_ibero/features/user_management/domain/repositories/user_repository.dart';

abstract class UserState {
  const UserState();
}

class UserInitial extends UserState {
  const UserInitial();
}

class UserLoading extends UserState {
  const UserLoading();
}

class UserLoaded extends UserState {
  final List<User> users;
  const UserLoaded(this.users);
}

class UserError extends UserState {
  final String message;
  const UserError(this.message);
}

class UserController extends StateNotifier<UserState> {
  final UserRepository _repository;

  UserController(this._repository) : super(const UserInitial());

  Future<void> loadUsers({String? departmentId, String? searchQuery}) async {
    state = const UserLoading();
    try {
      final users = await _repository.getUsers(departmentId: departmentId, searchQuery: searchQuery);
      state = UserLoaded(users);
    } catch (e) {
      state = UserError(e.toString());
    }
  }

  Future<void> createUser(User user) async {
    try {
      await _repository.createUser(user);
      await loadUsers();
    } catch (e) {
      state = UserError(e.toString());
    }
  }

  Future<void> updateUser(User user) async {
    try {
      await _repository.updateUser(user);
      await loadUsers();
    } catch (e) {
      state = UserError(e.toString());
    }
  }

  Future<void> deleteUser(String id) async {
    try {
      await _repository.deleteUser(id);
      await loadUsers();
    } catch (e) {
      state = UserError(e.toString());
    }
  }

  Future<void> deleteUsers(List<String> ids) async {
    try {
      await _repository.deleteUsers(ids);
      await loadUsers();
    } catch (e) {
      state = UserError(e.toString());
    }
  }
}

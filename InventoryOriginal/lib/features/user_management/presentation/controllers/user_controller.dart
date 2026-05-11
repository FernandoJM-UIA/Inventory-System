import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:inventory_ibero/features/auth/domain/entities/user.dart';
import 'package:inventory_ibero/features/auth/data/models/user_model.dart';
import 'package:inventory_ibero/features/user_management/domain/repositories/user_repository.dart';
import 'package:inventory_ibero/core/network/exceptions/api_exception.dart';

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
      _handleError(e);
    }
  }

  Future<void> createUser(User user) async {
    try {
      await _repository.createUser(user);
      await loadUsers();
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> updateUser(User user) async {
    try {
      await _repository.updateUser(user);
      await loadUsers();
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> deleteUser(String id) async {
    try {
      await _repository.deleteUser(id);
      await loadUsers();
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  Future<void> deleteUsers(List<String> ids) async {
    try {
      await _repository.deleteUsers(ids);
      await loadUsers();
    } catch (e) {
      _handleError(e);
      rethrow;
    }
  }

  void _handleError(Object e) {
    String message = e.toString();

    // 1. Unwrap DioException to get the inner domain exception (ApiException)
    if (e is DioException) {
      if (e.error != null) {
        return _handleError(e.error!); // Recurse with the actual error
      }
      message = e.message ?? "A network error occurred.";
    }

    // 2. Handle ValidationException (422) with field-specific details
    if (e is ValidationException) {
      final buffer = StringBuffer();
      e.errors.forEach((field, errors) {
        for (var error in errors) {
          buffer.writeln(error);
        }
      });
      message = buffer.toString().trim();
      if (message.isEmpty) message = e.message;
    } 
    // 3. Handle generic ApiException or other domain exceptions
    else if (e is ApiException) {
      message = e.message;
    }

    // 4. Final Cleanup
    if (message.contains('DioException') && message.contains('null')) {
      message = "A network error occurred. Please check your connection.";
    }
    if (message.startsWith('Exception: ')) {
      message = message.replaceFirst('Exception: ', '');
    }
    if (message.startsWith('ApiException: ')) {
      message = message.replaceFirst('ApiException: ', '');
    }

    state = UserError(message);
  }
}

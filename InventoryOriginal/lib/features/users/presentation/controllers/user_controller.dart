import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/user_repository.dart';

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

  UserController(this._repository) : super(const UserInitial()) {
    fetchUsers();
  }

  Future<void> fetchUsers({String? search}) async {
    state = const UserLoading();
    try {
      final users = await _repository.getUsers(search: search);
      state = UserLoaded(users);
    } catch (e) {
      state = UserError(e.toString());
    }
  }
}

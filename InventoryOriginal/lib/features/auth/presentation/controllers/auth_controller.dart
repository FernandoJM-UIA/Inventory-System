import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/auth/domain/entities/user.dart';
import 'package:inventory_ibero/features/auth/domain/repositories/auth_repository.dart';

abstract class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthAuthenticated extends AuthState {
  final User user;
  const AuthAuthenticated(this.user);
}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
}

class AuthController extends StateNotifier<AuthState> {
  final AuthRepository _repository;

  AuthController(this._repository) : super(const AuthInitial()) {
    checkSession();
  }

  Future<void> checkSession() async {
    state = const AuthLoading();
    try {
      final user = await _repository.getCurrentUser();
      if (user != null) {
        state = AuthAuthenticated(user);
      } else {
        state = const AuthInitial();
      }
    } catch (e) {
      state = const AuthInitial();
    }
  }

  Future<void> login(String email, String password) async {
    state = const AuthLoading();
    try {
      final user = await _repository.login(email, password);
      state = AuthAuthenticated(user);
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  Future<void> loginAsGuest() async {
    state = const AuthLoading();
    // Simulate a short delay
    await Future.delayed(const Duration(milliseconds: 500));
    
    final guestUser = User(
      id: 'guest',
      email: 'guest@inventory.app',
      firstName: 'Guest',
      lastName: 'User',
      role: UserRole.guest,
    );
    
    state = AuthAuthenticated(guestUser);
  }

  Future<void> logout() async {
    await _repository.logout();
    state = const AuthInitial();
  }
}

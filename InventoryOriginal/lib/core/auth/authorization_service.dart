import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/auth/domain/entities/user.dart';
import '../../features/auth/presentation/controllers/auth_controller.dart';

/// Centralized permission engine for the application.
/// Provides reactive access to user capabilities.
class AuthorizationService {
  final User? _user;
  final Future<void> Function()? _refreshSession;

  AuthorizationService(this._user, [this._refreshSession]);

  /// Refresh the user's permissions by pulling the latest session from the backend.
  Future<void> refreshPermissions() async {
    if (_refreshSession != null) {
      await _refreshSession!();
    }
  }

  /// Checks if the current user has a specific permission.
  bool can(String permission) {
    if (_user == null) return false;
    // Admins have bypass for everything
    if (_user.role == UserRole.admin) return true;
    return _user.can(permission);
  }

  /// Checks if the current user has any of the given permissions.
  bool canAny(List<String> permissions) {
    if (_user == null) return false;
    if (_user.role == UserRole.admin) return true;
    return _user.canAny(permissions);
  }

  /// Checks if the current user has all of the given permissions.
  bool canAll(List<String> permissions) {
    if (_user == null) return false;
    if (_user.role == UserRole.admin) return true;
    return _user.canAll(permissions);
  }

  /// Returns true if the user is an admin (used for high-level UI gating only).
  bool get isAdmin => _user?.role == UserRole.admin;
  
  /// Returns true if the user is authenticated.
  bool get isAuthenticated => _user != null;
  
  /// Get the current effective permissions list.
  List<String> get effectivePermissions => _user?.effectivePermissions ?? const [];
}

/// Provider for the AuthorizationService.
/// Watches the AuthController to ensure permissions are always up to date with the session.
final authorizationServiceProvider = Provider<AuthorizationService>((ref) {
  final authState = ref.watch(authControllerProvider);
  
  User? user;
  if (authState is AuthAuthenticated) {
    user = authState.user;
  }
  
  return AuthorizationService(
    user,
    () => ref.read(authControllerProvider.notifier).checkSession(),
  );
});

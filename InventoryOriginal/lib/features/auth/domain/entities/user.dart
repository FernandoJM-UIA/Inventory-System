import 'package:equatable/equatable.dart';

enum UserRole { admin, supervisor, employee, auditor, guest }

class Role extends Equatable {
  final String id;
  final String name;

  const Role({required this.id, required this.name});

  @override
  List<Object?> get props => [id, name];
}

class User extends Equatable {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final UserRole role; // Primary role for UI logic fallback
  final List<Role> allRoles; // All roles returned by backend
  final String? employeeNumber;
  final String? photoUrl;
  final String? departmentId;
  final String? buildingId;
  final String? levelId;
  final String? managerId;
  final bool isActive;
  final List<String> effectivePermissions;

  const User({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.allRoles = const [],
    this.employeeNumber,
    this.photoUrl,
    this.departmentId,
    this.buildingId,
    this.levelId,
    this.managerId,
    this.isActive = true,
    this.effectivePermissions = const [],
  });

  /// Checks if the user has a specific permission code.
  bool can(String permission) {
    return effectivePermissions.contains(permission);
  }

  /// Checks if the user has any of the given permission codes.
  bool canAny(List<String> permissions) {
    return permissions.any((p) => effectivePermissions.contains(p));
  }

  /// Checks if the user has all of the given permission codes.
  bool canAll(List<String> permissions) {
    return permissions.every((p) => effectivePermissions.contains(p));
  }

  @override
  List<Object?> get props => [
        id,
        email,
        firstName,
        lastName,
        role,
        allRoles,
        employeeNumber,
        photoUrl,
        departmentId,
        buildingId,
        levelId,
        managerId,
        isActive,
        effectivePermissions,
      ];
}

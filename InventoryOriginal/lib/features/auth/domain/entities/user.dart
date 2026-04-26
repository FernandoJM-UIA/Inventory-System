import 'package:equatable/equatable.dart';

enum UserRole { admin, employee, guest }

class User extends Equatable {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final UserRole role;
  final String? employeeNumber;
  final String? photoUrl;
  final String? departmentId;
  final String? buildingId;
  final String? levelId;
  final bool isActive;
  final List<String> effectivePermissions;

  const User({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.employeeNumber,
    this.photoUrl,
    this.departmentId,
    this.buildingId,
    this.levelId,
    this.isActive = true,
    this.effectivePermissions = const [],
  });

  @override
  List<Object?> get props => [
        id,
        email,
        firstName,
        lastName,
        role,
        employeeNumber,
        photoUrl,
        departmentId,
        buildingId,
        levelId,
        isActive,
        effectivePermissions,
      ];
}

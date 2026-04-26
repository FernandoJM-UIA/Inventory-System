import 'package:equatable/equatable.dart';

enum UserRole { admin, employee, guest }

class UserProfile extends Equatable {
  final String uid;
  final String email;
  final String firstName;
  final String lastName;
  final String employeeId;
  final UserRole role;
  final String departmentId;
  final String buildingId;
  final String levelId;
  final String extension;
  final String photoUrl;
  final bool isActive;

  const UserProfile({
    required this.uid,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.employeeId,
    required this.role,
    required this.departmentId,
    required this.buildingId,
    required this.levelId,
    required this.extension,
    required this.photoUrl,
    required this.isActive,
  });

  @override
  List<Object?> get props => [
        uid,
        email,
        firstName,
        lastName,
        employeeId,
        role,
        departmentId,
        buildingId,
        levelId,
        extension,
        photoUrl,
        isActive,
      ];
}

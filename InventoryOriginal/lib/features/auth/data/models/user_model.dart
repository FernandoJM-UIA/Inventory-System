import 'package:inventory_ibero/features/auth/domain/entities/user.dart';

class UserModel extends User {
  const UserModel({
    required super.id,
    required super.email,
    required super.firstName,
    required super.lastName,
    required super.role,
    super.employeeNumber,
    super.photoUrl,
    super.departmentId,
    super.buildingId,
    super.levelId,
    super.isActive,
    super.effectivePermissions,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'],
      email: json['email'],
      firstName: json['firstName'],
      lastName: json['lastName'],
      role: UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == json['role'],
        orElse: () => UserRole.employee,
      ),
      employeeNumber: json['employeeNumber'],
      photoUrl: json['photoUrl'],
      departmentId: json['departmentId'],
      buildingId: json['buildingId'],
      levelId: json['levelId'],
      isActive: json['isActive'] ?? true,
      effectivePermissions: List<String>.from(json['effectivePermissions'] ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'role': role.toString().split('.').last,
      'employeeNumber': employeeNumber,
      'photoUrl': photoUrl,
      'departmentId': departmentId,
      'buildingId': buildingId,
      'levelId': levelId,
      'isActive': isActive,
      'effectivePermissions': effectivePermissions,
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? firstName,
    String? lastName,
    UserRole? role,
    String? employeeNumber,
    String? photoUrl,
    String? departmentId,
    String? buildingId,
    String? levelId,
    bool? isActive,
    List<String>? effectivePermissions,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role ?? this.role,
      employeeNumber: employeeNumber ?? this.employeeNumber,
      photoUrl: photoUrl ?? this.photoUrl,
      departmentId: departmentId ?? this.departmentId,
      buildingId: buildingId ?? this.buildingId,
      levelId: levelId ?? this.levelId,
      isActive: isActive ?? this.isActive,
      effectivePermissions: effectivePermissions ?? this.effectivePermissions,
    );
  }

  factory UserModel.fromEntity(User user) {
    return UserModel(
      id: user.id,
      email: user.email,
      firstName: user.firstName,
      lastName: user.lastName,
      role: user.role,
      employeeNumber: user.employeeNumber,
      photoUrl: user.photoUrl,
      departmentId: user.departmentId,
      buildingId: user.buildingId,
      levelId: user.levelId,
      isActive: user.isActive,
      effectivePermissions: user.effectivePermissions,
    );
  }

  User toEntity() {
    return User(
      id: id,
      email: email,
      firstName: firstName,
      lastName: lastName,
      role: role,
      employeeNumber: employeeNumber,
      photoUrl: photoUrl,
      departmentId: departmentId,
      buildingId: buildingId,
      levelId: levelId,
      isActive: isActive,
      effectivePermissions: effectivePermissions,
    );
  }
}

import 'package:inventory_ibero/features/auth/domain/entities/user.dart';

class RoleModel extends Role {
  const RoleModel({required super.id, required super.name});

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: json['id'],
      name: json['name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
    };
  }
}

class UserModel extends User {
  const UserModel({
    required super.id,
    required super.email,
    required super.firstName,
    required super.lastName,
    required super.role,
    super.allRoles,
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
      allRoles: (json['allRoles'] as List?)
          ?.map((e) => RoleModel.fromJson(e as Map<String, dynamic>))
          .toList() ?? const [],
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
      'allRoles': allRoles.map((e) => RoleModel(id: e.id, name: e.name).toJson()).toList(),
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
    List<Role>? allRoles,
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
      allRoles: allRoles ?? this.allRoles,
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
      allRoles: user.allRoles,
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
      allRoles: allRoles,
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

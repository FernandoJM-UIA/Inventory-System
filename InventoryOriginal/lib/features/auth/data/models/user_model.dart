import 'package:inventory_ibero/features/auth/domain/entities/user.dart';

class RoleModel extends Role {
  const RoleModel({required super.id, required super.name});

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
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
  final String? password;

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
    super.managerId,
    super.isActive,
    super.effectivePermissions,
    this.password,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rolesJson = (json['allRoles'] is List ? json['allRoles'] as List : (json['roles'] is List ? json['roles'] as List : []));
    final rolesList = rolesJson.map((e) => RoleModel.fromJson(e as Map<String, dynamic>)).toList();
    
    // Extract primary role: check 'role' field first, then roles list
    String roleStr = json['role']?.toString() ?? '';
    if (roleStr.isEmpty && rolesList.isNotEmpty) {
      final roleNames = rolesList.map((r) => r.name.toLowerCase()).toList();
      if (roleNames.contains('admin')) {
        roleStr = 'admin';
      } else if (roleNames.contains('supervisor')) {
        roleStr = 'supervisor';
      } else if (roleNames.contains('auditor')) {
        roleStr = 'auditor';
      } else if (roleNames.contains('employee')) {
        roleStr = 'employee';
      } else if (roleNames.contains('guest')) {
        roleStr = 'guest';
      }
    }

    return UserModel(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      firstName: json['firstName'] ?? json['first_name'] ?? '',
      lastName: json['lastName'] ?? json['last_name'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == roleStr,
        orElse: () => UserRole.employee,
      ),
      allRoles: rolesList,
      employeeNumber: json['employeeNumber']?.toString() ?? json['employee_number']?.toString(),
      photoUrl: json['photoUrl'] ?? json['profile_image_url'] ?? json['photo_url'],
      departmentId: json['departmentId']?.toString() ?? json['department_id']?.toString(),
      buildingId: json['buildingId']?.toString() ?? json['building_id']?.toString(),
      levelId: json['levelId']?.toString() ?? json['level_id']?.toString(),
      managerId: json['managerId']?.toString() ?? json['manager_id']?.toString(),
      isActive: json['isActive'] ?? json['is_active'] ?? true,
      effectivePermissions: List<String>.from(json['effectivePermissions'] ?? json['effective_permissions'] ?? []),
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
      'managerId': managerId,
      'isActive': isActive,
      'effectivePermissions': effectivePermissions,
    };
  }

  /// Converts the model to a JSON structure expected by the backend for create/update.
  Map<String, dynamic> toRequestJson() {
    return {
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'employee_number': employeeNumber,
      'department_id': departmentId,
      'building_id': buildingId,
      'level_id': levelId,
      'manager_id': managerId,
      'is_active': isActive,
      'role': role.toString().split('.').last,
      if (photoUrl != null && photoUrl!.startsWith('http')) 'profile_image_url': photoUrl,
      if (password != null) 'password': password,
    };
  }

  /// Returns true if the photoUrl points to a local file on the device.
  bool get isLocalPhoto => photoUrl != null && !photoUrl!.startsWith('http');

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
    String? managerId,
    bool? isActive,
    List<String>? effectivePermissions,
    String? password,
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
      managerId: managerId ?? this.managerId,
      isActive: isActive ?? this.isActive,
      effectivePermissions: effectivePermissions ?? this.effectivePermissions,
      password: password ?? this.password,
    );
  }

  factory UserModel.fromEntity(User user, {String? password}) {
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
      managerId: user.managerId,
      isActive: user.isActive,
      effectivePermissions: user.effectivePermissions,
      password: password,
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
      managerId: managerId,
      isActive: isActive,
      effectivePermissions: effectivePermissions,
    );
  }
}

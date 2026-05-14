import 'package:equatable/equatable.dart';

class Permission extends Equatable {
  final String id;
  final String code;
  final String description;

  const Permission({
    required this.id,
    required this.code,
    required this.description,
  });

  factory Permission.fromJson(Map<String, dynamic> json) {
    return Permission(
      id: json['id'] as String,
      code: json['code'] as String,
      description: json['description'] as String,
    );
  }

  @override
  List<Object?> get props => [id, code, description];
}

class RoleSummary extends Equatable {
  final String id;
  final String name;
  final int userCount;
  final int permissionCount;
  final bool isBaseRole;

  const RoleSummary({
    required this.id,
    required this.name,
    required this.userCount,
    required this.permissionCount,
    required this.isBaseRole,
  });

  factory RoleSummary.fromJson(Map<String, dynamic> json) {
    return RoleSummary(
      id: json['id'] as String,
      name: json['name'] as String,
      userCount: json['user_count'] as int,
      permissionCount: json['permission_count'] as int,
      isBaseRole: json['is_base_role'] as bool,
    );
  }

  @override
  List<Object?> get props => [id, name, userCount, permissionCount, isBaseRole];
}

class RoleDetail extends Equatable {
  final String id;
  final String name;
  final bool isBaseRole;
  final List<String> permissions;

  const RoleDetail({
    required this.id,
    required this.name,
    required this.isBaseRole,
    required this.permissions,
  });

  factory RoleDetail.fromJson(Map<String, dynamic> json) {
    return RoleDetail(
      id: json['id'] as String,
      name: json['name'] as String,
      isBaseRole: json['is_base_role'] as bool,
      permissions: List<String>.from(json['permissions'] as List),
    );
  }

  @override
  List<Object?> get props => [id, name, isBaseRole, permissions];
}

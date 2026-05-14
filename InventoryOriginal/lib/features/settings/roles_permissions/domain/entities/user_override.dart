import 'package:equatable/equatable.dart';

class UserRolePermission extends Equatable {
  final String code;
  final String description;

  const UserRolePermission({
    required this.code,
    required this.description,
  });

  factory UserRolePermission.fromJson(Map<String, dynamic> json) {
    return UserRolePermission(
      code: json['code'] as String,
      description: json['description'] as String,
    );
  }

  @override
  List<Object?> get props => [code, description];
}

class UserDirectOverride extends Equatable {
  final String id;
  final String code;
  final String description;
  final String effect;
  final String status;
  final String? validFrom;
  final String? validUntil;
  final String? grantedBy;

  const UserDirectOverride({
    required this.id,
    required this.code,
    required this.description,
    required this.effect,
    required this.status,
    this.validFrom,
    this.validUntil,
    this.grantedBy,
  });

  factory UserDirectOverride.fromJson(Map<String, dynamic> json) {
    return UserDirectOverride(
      id: json['id'] as String,
      code: json['code'] as String,
      description: json['description'] as String,
      effect: json['effect'] as String,
      status: json['status'] as String,
      validFrom: json['valid_from'] as String?,
      validUntil: json['valid_until'] as String?,
      grantedBy: json['granted_by'] as String?,
    );
  }

  bool get isAllow => effect == 'allow';
  bool get isDeny => effect == 'deny';
  bool get isActive => status == 'active';
  bool get isExpired => status == 'expired';
  bool get isScheduled => status == 'scheduled';

  @override
  List<Object?> get props => [id, code, description, effect, status, validFrom, validUntil, grantedBy];
}

class UserPermissions extends Equatable {
  final List<UserRolePermission> rolePermissions;
  final List<UserDirectOverride> directPermissions;
  final List<String> effectivePermissions;

  const UserPermissions({
    required this.rolePermissions,
    required this.directPermissions,
    required this.effectivePermissions,
  });

  factory UserPermissions.fromJson(Map<String, dynamic> json) {
    return UserPermissions(
      rolePermissions: (json['role_permissions'] as List)
          .map((e) => UserRolePermission.fromJson(e))
          .toList(),
      directPermissions: (json['direct_permissions'] as List)
          .map((e) => UserDirectOverride.fromJson(e))
          .toList(),
      effectivePermissions: List<String>.from(json['effective_permissions'] as List),
    );
  }

  @override
  List<Object?> get props => [rolePermissions, directPermissions, effectivePermissions];
}

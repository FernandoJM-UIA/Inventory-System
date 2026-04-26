import '../../domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.uid,
    required super.email,
    required super.firstName,
    required super.lastName,
    required super.employeeId,
    required super.role,
    required super.departmentId,
    required super.buildingId,
    required super.levelId,
    required super.extension,
    required super.photoUrl,
    required super.isActive,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      uid: json['uid'] ?? '',
      email: json['email'] ?? '',
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      employeeId: json['employeeId'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.toString().split('.').last == json['role'],
        orElse: () => UserRole.guest,
      ),
      departmentId: json['departmentId'] ?? '',
      buildingId: json['buildingId'] ?? '',
      levelId: json['levelId'] ?? '',
      extension: json['extension'] ?? '',
      photoUrl: json['photoUrl'] ?? '',
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'employeeId': employeeId,
      'role': role.toString().split('.').last,
      'departmentId': departmentId,
      'buildingId': buildingId,
      'levelId': levelId,
      'extension': extension,
      'photoUrl': photoUrl,
      'isActive': isActive,
    };
  }

  factory UserProfileModel.fromEntity(UserProfile entity) {
    return UserProfileModel(
      uid: entity.uid,
      email: entity.email,
      firstName: entity.firstName,
      lastName: entity.lastName,
      employeeId: entity.employeeId,
      role: entity.role,
      departmentId: entity.departmentId,
      buildingId: entity.buildingId,
      levelId: entity.levelId,
      extension: entity.extension,
      photoUrl: entity.photoUrl,
      isActive: entity.isActive,
    );
  }
}

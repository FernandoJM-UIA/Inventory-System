import '../../domain/entities/user.dart';

class UserProfileModel {
  final String uid;
  final String role;
  final String email;
  final String fullName;
  final String department;
  final String employeeId;
  final String authorizingDirector;
  final String extension;
  final String building;
  final String level;
  final String photoUrl;

  UserProfileModel({
    required this.uid,
    required this.email,
    required this.role,
    required this.fullName,
    required this.department,
    required this.employeeId,
    this.authorizingDirector = 'N/A',
    this.extension = 'N/A',
    this.building = 'N/A',
    this.level = 'N/A',
    this.photoUrl = '',
  });

  /// Deserialize from generic Map (Firebase-agnostic)
  factory UserProfileModel.fromMap(Map<String, dynamic> data, String id) {
    return UserProfileModel(
      uid: id,
      email: data['email'] ?? '',
      role: data['role'] ?? '',
      fullName: data['fullName'] ?? '',
      department: data['department'] ?? '',
      employeeId: data['employeeId'] ?? '',
      authorizingDirector: data['authorizingDirector'] ?? 'N/A',
      extension: data['extension'] ?? 'N/A',
      building: data['building'] ?? 'N/A',
      level: data['level'] ?? 'N/A',
      photoUrl: data['photoUrl'] ?? '',
    );
  }

  /// Serialize to generic Map (Firebase-agnostic)
  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'role': role,
      'fullName': fullName,
      'department': department,
      'employeeId': employeeId,
      'authorizingDirector': authorizingDirector,
      'extension': extension,
      'building': building,
      'level': level,
      'photoUrl': photoUrl,
    };
  }

  /// Convert to domain entity
  UserProfile toEntity() {
    return UserProfile(
      uid: uid,
      role: role,
      fullName: fullName,
      department: department,
      employeeId: employeeId,
      authorizingDirector: authorizingDirector,
      extension: extension,
      building: building,
      level: level,
      email: email,
      photoUrl: photoUrl,
    );
  }

  /// Convert from domain entity
  factory UserProfileModel.fromEntity(UserProfile entity) {
    return UserProfileModel(
      uid: entity.uid,
      role: entity.role,
      fullName: entity.fullName,
      department: entity.department,
      employeeId: entity.employeeId,
      authorizingDirector: entity.authorizingDirector,
      extension: entity.extension,
      building: entity.building,
      level: entity.level,
      email: entity.email,
      photoUrl: entity.photoUrl,
    );
  }
}

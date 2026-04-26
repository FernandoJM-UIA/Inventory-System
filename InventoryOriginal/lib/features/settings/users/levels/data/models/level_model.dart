import '../../domain/entities/level.dart';

class LevelModel extends Level {
  const LevelModel({
    required super.id,
    required super.name,
    super.description,
    required super.rank,
    super.isActive,
  });

  factory LevelModel.fromJson(Map<String, dynamic> json) {
    return LevelModel(
      id: json['id'],
      name: json['name'],
      description: json['description'],
      rank: json['rank'] ?? 0,
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'rank': rank,
      'isActive': isActive,
    };
  }

  factory LevelModel.fromEntity(Level entity) {
    return LevelModel(
      id: entity.id,
      name: entity.name,
      description: entity.description,
      rank: entity.rank,
      isActive: entity.isActive,
    );
  }
}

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
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      rank: json['rank'] is int ? json['rank'] : int.tryParse(json['rank']?.toString() ?? '0') ?? 0,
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

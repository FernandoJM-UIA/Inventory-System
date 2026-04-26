import '../../domain/entities/master_data.dart';

class MasterDataModel extends MasterData {
  const MasterDataModel({
    required super.id,
    required super.type,
    required super.name,
    super.description,
    super.isActive,
  });

  factory MasterDataModel.fromJson(Map<String, dynamic> json) {
    return MasterDataModel(
      id: json['id'],
      type: MasterDataType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => MasterDataType.department,
      ),
      name: json['name'],
      description: json['description'],
      isActive: json['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toString().split('.').last,
      'name': name,
      'description': description,
      'isActive': isActive,
    };
  }

  factory MasterDataModel.fromEntity(MasterData item) {
    return MasterDataModel(
      id: item.id,
      type: item.type,
      name: item.name,
      description: item.description,
      isActive: item.isActive,
    );
  }
}

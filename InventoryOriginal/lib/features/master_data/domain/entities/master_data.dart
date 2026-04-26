import 'package:equatable/equatable.dart';

enum MasterDataType { department, building, section, level }

class MasterData extends Equatable {
  final String id;
  final MasterDataType type;
  final String name;
  final String? description;
  final bool isActive;

  const MasterData({
    required this.id,
    required this.type,
    required this.name,
    this.description,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [id, type, name, description, isActive];
}

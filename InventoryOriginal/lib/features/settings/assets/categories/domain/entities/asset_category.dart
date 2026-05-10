import 'package:equatable/equatable.dart';

class AssetCategory extends Equatable {
  final String id;
  final String name;
  final bool isActive;

  const AssetCategory({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  AssetCategory copyWith({
    String? id,
    String? name,
    bool? isActive,
  }) {
    return AssetCategory(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, isActive];
}

import 'package:equatable/equatable.dart';

class Building extends Equatable {
  final String id;
  final String name;
  final bool isActive;

  const Building({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  Building copyWith({
    String? id,
    String? name,
    bool? isActive,
  }) {
    return Building(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, isActive];
}

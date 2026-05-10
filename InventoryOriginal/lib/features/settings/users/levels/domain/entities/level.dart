import 'package:equatable/equatable.dart';

class Level extends Equatable {
  final String id;
  final String name;
  final bool isActive;

  const Level({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  Level copyWith({
    String? id,
    String? name,
    bool? isActive,
  }) {
    return Level(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, isActive];
}

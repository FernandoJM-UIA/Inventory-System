import 'package:equatable/equatable.dart';

class Level extends Equatable {
  final String id;
  final String name;
  final String? description;
  final int rank;
  final bool isActive;

  const Level({
    required this.id,
    required this.name,
    this.description,
    required this.rank,
    this.isActive = true,
  });

  Level copyWith({
    String? id,
    String? name,
    String? description,
    int? rank,
    bool? isActive,
  }) {
    return Level(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      rank: rank ?? this.rank,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, description, rank, isActive];
}

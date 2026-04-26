import 'package:equatable/equatable.dart';

class Department extends Equatable {
  final String id;
  final String name;
  final String? description;
  final bool isActive;

  const Department({
    required this.id,
    required this.name,
    this.description,
    this.isActive = true,
  });

  Department copyWith({
    String? id,
    String? name,
    String? description,
    bool? isActive,
  }) {
    return Department(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, description, isActive];
}

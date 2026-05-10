import 'package:equatable/equatable.dart';

class Department extends Equatable {
  final String id;
  final String name;
  final bool isActive;

  const Department({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  Department copyWith({
    String? id,
    String? name,
    bool? isActive,
  }) {
    return Department(
      id: id ?? this.id,
      name: name ?? this.name,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, isActive];
}

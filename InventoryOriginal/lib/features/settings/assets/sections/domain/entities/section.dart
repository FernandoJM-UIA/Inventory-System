import 'package:equatable/equatable.dart';

class Section extends Equatable {
  final String id;
  final String name;       // e.g., "Aisle 1"
  final String? description; 
  final bool isActive;

  const Section({
    required this.id,
    required this.name,
    this.description,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [id, name, description, isActive];
}

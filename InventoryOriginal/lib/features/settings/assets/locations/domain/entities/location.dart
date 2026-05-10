import 'package:equatable/equatable.dart';

class Location extends Equatable {
  final String id;
  final String name;       // e.g., "Warehouse A"
  final bool isActive;

  const Location({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [id, name, isActive];
}

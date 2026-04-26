import 'package:equatable/equatable.dart';

class UnitOfMeasure extends Equatable {
  final String id;
  final String name;       // e.g., "Kilogram", "Piece"
  final String abbreviation; // e.g., "kg", "pcs"
  final bool isActive;

  const UnitOfMeasure({
    required this.id,
    required this.name,
    required this.abbreviation,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [id, name, abbreviation, isActive];
}

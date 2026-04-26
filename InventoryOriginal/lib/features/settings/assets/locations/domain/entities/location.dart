import 'package:equatable/equatable.dart';

class Location extends Equatable {
  final String id;
  final String name;       // e.g., "Warehouse A"
  final String address;    // e.g., "123 Main St"
  final bool isActive;

  const Location({
    required this.id,
    required this.name,
    required this.address,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [id, name, address, isActive];
}

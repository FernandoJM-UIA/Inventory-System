import 'package:equatable/equatable.dart';

class Building extends Equatable {
  final String id;
  final String name;
  final String address;
  final bool isActive;

  const Building({
    required this.id,
    required this.name,
    required this.address,
    this.isActive = true,
  });

  Building copyWith({
    String? id,
    String? name,
    String? address,
    bool? isActive,
  }) {
    return Building(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, name, address, isActive];
}

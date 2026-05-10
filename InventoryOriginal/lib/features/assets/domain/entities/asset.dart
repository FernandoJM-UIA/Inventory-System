import 'package:equatable/equatable.dart';

enum AssetStatus { available, assigned, maintenance, lost, writtenOff }

class Asset extends Equatable {
  final String id;
  final String name;
  final String serialNumber;
  final String uiaNumber;
  final String categoryId;
  final String locationId;
  final String unitOfMeasureId;
  final AssetStatus status;
  final String? assignedUserId;
  final String? authorizerName;
  final DateTime? assignedDate;
  final DateTime? deadlineDate;
  final String imageUrl;
  final DateTime createdAt;

  final String? customNotes;

  const Asset({
    required this.id,
    required this.name,
    required this.serialNumber,
    required this.uiaNumber,
    required this.categoryId,
    required this.locationId,
    required this.unitOfMeasureId,
    required this.status,
    this.assignedUserId,
    this.authorizerName,
    this.assignedDate,
    this.deadlineDate,
    required this.imageUrl,
    required this.createdAt,
    this.customNotes,
  });

  // Getter for UI compatibility
  String get unitOfMeasure => unitOfMeasureId;

  @override
  List<Object?> get props => [
        id,
        name,
        serialNumber,
        uiaNumber,
        categoryId,
        locationId,
        unitOfMeasureId,
        status,
        assignedUserId,
        authorizerName,
        assignedDate,
        deadlineDate,
        imageUrl,
        createdAt,
        customNotes,
      ];
}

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

  // Display fields (optional)
  final String? categoryName;
  final String? locationName;
  final String? unitOfMeasureName;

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
    this.categoryName,
    this.locationName,
    this.unitOfMeasureName,
  });

  // Getter for UI compatibility
  String get unitOfMeasure => unitOfMeasureName ?? unitOfMeasureId;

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
        categoryName,
        locationName,
        unitOfMeasureName,
      ];
}

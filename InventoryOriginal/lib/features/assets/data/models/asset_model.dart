import '../../domain/entities/asset.dart';

class AssetModel extends Asset {
  const AssetModel({
    required super.id,
    required super.name,
    required super.serialNumber,
    required super.uiaNumber,
    required super.categoryId,
    required super.locationId,
    required super.unitOfMeasureId,
    required super.status,
    super.assignedUserId,
    super.authorizerName,
    super.assignedDate,
    super.deadlineDate,
    required super.imageUrl,
    required super.createdAt,
    super.customNotes,
  });

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    return AssetModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      serialNumber: json['serial_number']?.toString() ?? '',
      uiaNumber: json['uia_number']?.toString() ?? '',
      categoryId: json['category'] != null ? (json['category']['name']?.toString() ?? '') : '',
      locationId: json['location'] != null ? (json['location']['name']?.toString() ?? '') : '',
      unitOfMeasureId: json['unit_of_measure'] != null ? (json['unit_of_measure']['name']?.toString() ?? '') : '',
      status: AssetStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status']?.toString(),
        orElse: () => AssetStatus.available,
      ),
      assignedUserId: json['assigned_to_user'] != null ? json['assigned_to_user']['full_name']?.toString() : null,
      authorizerName: null,
      assignedDate: json['current_assignment'] != null && json['current_assignment']['assigned_at'] != null
          ? DateTime.tryParse(json['current_assignment']['assigned_at']?.toString() ?? '')
          : null,
      deadlineDate: json['current_assignment'] != null && json['current_assignment']['return_deadline'] != null
          ? DateTime.tryParse(json['current_assignment']['return_deadline']?.toString() ?? '')
          : null,
      imageUrl: json['image_url']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
      customNotes: json['notes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'serialNumber': serialNumber,
      'uiaNumber': uiaNumber,
      'categoryId': categoryId,
      'locationId': locationId,
      'unitOfMeasureId': unitOfMeasureId,
      'status': status.toString().split('.').last,
      'assignedUserId': assignedUserId,
      'authorizerName': authorizerName,
      'assignedDate': assignedDate?.toIso8601String(),
      'deadlineDate': deadlineDate?.toIso8601String(),
      'imageUrl': imageUrl,
      'createdAt': createdAt.toIso8601String(),
      'customNotes': customNotes,
    };
  }

  factory AssetModel.fromEntity(Asset entity) {
    return AssetModel(
      id: entity.id,
      name: entity.name,
      serialNumber: entity.serialNumber,
      uiaNumber: entity.uiaNumber,
      categoryId: entity.categoryId,
      locationId: entity.locationId,
      unitOfMeasureId: entity.unitOfMeasureId,
      status: entity.status,
      assignedUserId: entity.assignedUserId,
      authorizerName: entity.authorizerName,
      assignedDate: entity.assignedDate,
      deadlineDate: entity.deadlineDate,
      imageUrl: entity.imageUrl,
      createdAt: entity.createdAt,
      customNotes: entity.customNotes,
    );
  }

  Asset toEntity() {
    return Asset(
      id: id,
      name: name,
      serialNumber: serialNumber,
      uiaNumber: uiaNumber,
      categoryId: categoryId,
      locationId: locationId,
      unitOfMeasureId: unitOfMeasureId,
      status: status,
      assignedUserId: assignedUserId,
      authorizerName: authorizerName,
      assignedDate: assignedDate,
      deadlineDate: deadlineDate,
      imageUrl: imageUrl,
      createdAt: createdAt,
      customNotes: customNotes,
    );
  }
}

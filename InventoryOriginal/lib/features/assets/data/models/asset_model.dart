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
    super.categoryName,
    super.locationName,
    super.unitOfMeasureName,
  });

  factory AssetModel.fromJson(Map<String, dynamic> json) {
    return AssetModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      serialNumber: json['serial_number']?.toString() ?? json['serialNumber']?.toString() ?? '',
      uiaNumber: json['uia_number']?.toString() ?? json['uiaNumber']?.toString() ?? '',
      categoryId: (json['category'] != null && json['category'] is Map) 
          ? (json['category']['id']?.toString() ?? '') 
          : (json['category_id']?.toString() ?? ''),
      locationId: (json['location'] != null && json['location'] is Map) 
          ? (json['location']['id']?.toString() ?? '') 
          : (json['location_id']?.toString() ?? ''),
      unitOfMeasureId: (json['unit_of_measure'] != null && json['unit_of_measure'] is Map) 
          ? (json['unit_of_measure']['id']?.toString() ?? '') 
          : (json['unit_of_measure_id']?.toString() ?? ''),
      categoryName: (json['category'] != null && json['category'] is Map) 
          ? (json['category']['name']?.toString() ?? '') 
          : null,
      locationName: (json['location'] != null && json['location'] is Map) 
          ? (json['location']['name']?.toString() ?? '') 
          : null,
      unitOfMeasureName: (json['unit_of_measure'] != null && json['unit_of_measure'] is Map) 
          ? (json['unit_of_measure']['name']?.toString() ?? '') 
          : null,
      status: AssetStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status']?.toString(),
        orElse: () => AssetStatus.available,
      ),
      assignedUserId: (json['assigned_to_user'] != null && json['assigned_to_user'] is Map) 
          ? json['assigned_to_user']['full_name']?.toString() 
          : json['assigned_to_user_id']?.toString(),
      authorizerName: null,
      assignedDate: (json['current_assignment'] != null && json['current_assignment'] is Map && json['current_assignment']['assigned_at'] != null)
          ? DateTime.tryParse(json['current_assignment']['assigned_at']?.toString() ?? '')
          : (json['assigned_date'] != null ? DateTime.tryParse(json['assigned_date'].toString()) : null),
      deadlineDate: (json['current_assignment'] != null && json['current_assignment'] is Map && json['current_assignment']['return_deadline'] != null)
          ? DateTime.tryParse(json['current_assignment']['return_deadline']?.toString() ?? '')
          : (json['deadline_date'] != null ? DateTime.tryParse(json['deadline_date'].toString()) : null),
      imageUrl: json['image_url']?.toString() ?? json['imageUrl']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
      customNotes: json['notes']?.toString() ?? json['customNotes']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'serial_number': serialNumber,
      'uia_number': uiaNumber,
      'category_id': categoryId,
      'location_id': locationId,
      'unit_of_measure_id': unitOfMeasureId,
      'status': status.toString().split('.').last,
      'assigned_to_user_id': assignedUserId,
      'authorizer_name': authorizerName,
      'assigned_date': assignedDate?.toIso8601String(),
      'deadline_date': deadlineDate?.toIso8601String(),
      'image_url': imageUrl.isEmpty ? null : imageUrl,
      'created_at': createdAt.toIso8601String(),
      'notes': (customNotes?.isEmpty ?? true) ? null : customNotes,
    };
  }

  /// Only fields allowed by backend StoreAssetRequest / UpdateAssetRequest
  Map<String, dynamic> toRequestJson() {
    return {
      'name': name,
      'serial_number': serialNumber.isEmpty ? null : serialNumber,
      'uia_number': uiaNumber,
      'category_id': categoryId,
      'location_id': locationId,
      'unit_of_measure_id': unitOfMeasureId,
      if (imageUrl.isNotEmpty && imageUrl.startsWith('http')) 'image_url': imageUrl,
      'notes': (customNotes?.isEmpty ?? true) ? null : customNotes,
    };
  }
  /// Returns true if the imageUrl points to a local file on the device.
  bool get isLocalImage => imageUrl.isNotEmpty && !imageUrl.startsWith('http');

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

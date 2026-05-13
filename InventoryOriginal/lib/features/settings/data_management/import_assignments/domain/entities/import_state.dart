import 'package:equatable/equatable.dart';

enum ImportStatus { pending, valid, invalid, deleted, softDeleted, duplicate }

/// Wrapper for any item in the preview ensuring we track its state
class ImportItem<T> extends Equatable {
  final String id; // Temporary ID for UI tracking
  final T data;
  final ImportStatus status;
  final bool isNew; // Does not exist in DB yet
  final List<String> errorMessages;
  final List<String> warningMessages;

  const ImportItem({
    required this.id,
    required this.data,
    this.status = ImportStatus.pending,
    required this.isNew,
    this.errorMessages = const [],
    this.warningMessages = const [],
  });

  ImportItem<T> copyWith({
    T? data,
    ImportStatus? status,
    bool? isNew,
    List<String>? errorMessages,
    List<String>? warningMessages,
  }) {
    return ImportItem<T>(
      id: id,
      data: data ?? this.data,
      status: status ?? this.status,
      isNew: isNew ?? this.isNew,
      errorMessages: errorMessages ?? this.errorMessages,
      warningMessages: warningMessages ?? this.warningMessages,
    );
  }

  bool get isValid => errorMessages.isEmpty && status != ImportStatus.deleted;

  @override
  List<Object?> get props => [id, data, status, isNew, errorMessages, warningMessages];
}

class ImportSessionState extends Equatable {
  final String? sessionId; // UUID from backend
  final List<ImportItem<ParsingAsset>> assets;
  final List<ImportItem<ParsingUser>> users;
  final List<ImportItem<ParsingCategory>> categories;

  const ImportSessionState({
    this.sessionId,
    this.assets = const [],
    this.users = const [],
    this.categories = const [],
  });
  
  ImportSessionState copyWith({
    String? sessionId,
    List<ImportItem<ParsingAsset>>? assets,
    List<ImportItem<ParsingUser>>? users,
    List<ImportItem<ParsingCategory>>? categories,
  }) {
    return ImportSessionState(
      sessionId: sessionId ?? this.sessionId,
      assets: assets ?? this.assets,
      users: users ?? this.users,
      categories: categories ?? this.categories,
    );
  }
  
  bool get hasBlockingErrors => 
    assets.any((a) => a.errorMessages.isNotEmpty && a.status != ImportStatus.softDeleted) || 
    users.any((u) => u.errorMessages.isNotEmpty && u.status != ImportStatus.softDeleted);

  @override
  List<Object?> get props => [sessionId, assets, users, categories];
}


// Simplified entities for the parsing phase before they become full Domain Entities
class ParsingAsset extends Equatable {
  final String name;
  final String uiaNumber;
  final String serialNumber;
  final String categoryName; // Link to Category
  final String assignedUserTempId; // Link to ParsingUser.id
  final String? location;
  final String unitOfMeasure;
  
  // Backend Reconciliation Metadata (Crucial to avoid data loss on PATCH)
  final String? categoryId;
  final String? locationId;
  final String? unitId;
  final String? existingAssetId;
  final bool isDuplicate;
  
  const ParsingAsset({
      required this.name,
      required this.uiaNumber,
      required this.serialNumber,
      required this.categoryName,
      required this.assignedUserTempId,
      this.location,
      this.unitOfMeasure = 'piece',
      this.categoryId,
      this.locationId,
      this.unitId,
      this.existingAssetId,
      this.isDuplicate = false,
  });
  
  ParsingAsset copyWith({
    String? name,
    String? uiaNumber,
    String? serialNumber,
    String? categoryName,
    String? assignedUserTempId,
    String? location,
    String? unitOfMeasure,
    String? categoryId,
    String? locationId,
    String? unitId,
    String? existingAssetId,
    bool? isDuplicate,
  }) {
    return ParsingAsset(
      name: name ?? this.name,
      uiaNumber: uiaNumber ?? this.uiaNumber,
      serialNumber: serialNumber ?? this.serialNumber,
      categoryName: categoryName ?? this.categoryName,
      assignedUserTempId: assignedUserTempId ?? this.assignedUserTempId,
      location: location ?? this.location,
      unitOfMeasure: unitOfMeasure ?? this.unitOfMeasure,
      categoryId: categoryId ?? this.categoryId,
      locationId: locationId ?? this.locationId,
      unitId: unitId ?? this.unitId,
      existingAssetId: existingAssetId ?? this.existingAssetId,
      isDuplicate: isDuplicate ?? this.isDuplicate,
    );
  }

  @override
  List<Object?> get props => [
    name, uiaNumber, serialNumber, categoryName, assignedUserTempId, 
    location, unitOfMeasure, categoryId, locationId, unitId, 
    existingAssetId, isDuplicate
  ];
}

class ParsingUser extends Equatable {
  final String tempId; // Internal ID to link assets to this user during import
  final String firstName;
  final String lastName;
  final String email;
  final String employeeId; // Parsed or added
  
  // Backend Reconciliation Metadata
  final String? id; // Real DB ID if existing
  final String? departmentId;
  final String? departmentName;
  
  const ParsingUser({
      required this.tempId,
      required this.firstName,
      this.lastName = '',
      this.email = '',
      this.employeeId = '',
      this.id,
      this.departmentId,
      this.departmentName,
  });

  ParsingUser copyWith({
    String? firstName,
    String? lastName,
    String? email,
    String? employeeId,
    String? id,
    String? departmentId,
    String? departmentName,
  }) {
    return ParsingUser(
      tempId: tempId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      employeeId: employeeId ?? this.employeeId,
      id: id ?? this.id,
      departmentId: departmentId ?? this.departmentId,
      departmentName: departmentName ?? this.departmentName,
    );
  }

  @override
  List<Object?> get props => [tempId, firstName, lastName, email, employeeId, id, departmentId, departmentName];
}

class ParsingCategory extends Equatable {
  final String name;
  final String? matchedId; // If matched with existing DB category
  
  const ParsingCategory({
    required this.name,
    this.matchedId,
  });

  ParsingCategory copyWith({
    String? name,
    String? matchedId,
  }) {
    return ParsingCategory(
      name: name ?? this.name,
      matchedId: matchedId ?? this.matchedId,
    );
  }

  @override
  List<Object?> get props => [name, matchedId];
}

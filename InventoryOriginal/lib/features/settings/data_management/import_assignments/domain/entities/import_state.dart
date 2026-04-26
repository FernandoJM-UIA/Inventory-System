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
  final List<ImportItem<ParsingAsset>> assets;
  final List<ImportItem<ParsingUser>> users;
  final List<ImportItem<ParsingSection>> sections;

  const ImportSessionState({
    this.assets = const [],
    this.users = const [],
    this.sections = const [],
  });
  
  ImportSessionState copyWith({
    List<ImportItem<ParsingAsset>>? assets,
    List<ImportItem<ParsingUser>>? users,
    List<ImportItem<ParsingSection>>? sections,
  }) {
    return ImportSessionState(
      assets: assets ?? this.assets,
      users: users ?? this.users,
      sections: sections ?? this.sections,
    );
  }
  
  bool get hasBlockingErrors => 
    assets.any((a) => a.errorMessages.isNotEmpty && a.status != ImportStatus.softDeleted) || 
    users.any((u) => u.errorMessages.isNotEmpty && u.status != ImportStatus.softDeleted);

  @override
  List<Object?> get props => [assets, users, sections];
}


// Simplified entities for the parsing phase before they become full Domain Entities
class ParsingAsset extends Equatable {
  final String name;
  final String uiaNumber;
  final String serialNumber;
  final String sectionName; // Link to Section
  final String assignedUserTempId; // Link to ParsingUser.id
  final String? location;
  final String unitOfMeasure;
  
  const ParsingAsset({
      required this.name,
      required this.uiaNumber,
      required this.serialNumber,
      required this.sectionName,
      required this.assignedUserTempId,
      this.location,
      this.unitOfMeasure = 'piece',
  });
  
  ParsingAsset copyWith({
    String? name,
    String? uiaNumber,
    String? serialNumber,
    String? sectionName,
    String? assignedUserTempId,
    String? location,
    String? unitOfMeasure,
  }) {
    return ParsingAsset(
      name: name ?? this.name,
      uiaNumber: uiaNumber ?? this.uiaNumber,
      serialNumber: serialNumber ?? this.serialNumber,
      sectionName: sectionName ?? this.sectionName,
      assignedUserTempId: assignedUserTempId ?? this.assignedUserTempId,
      location: location ?? this.location,
      unitOfMeasure: unitOfMeasure ?? this.unitOfMeasure,
    );
  }

  @override
  List<Object?> get props => [name, uiaNumber, serialNumber, sectionName, assignedUserTempId, location, unitOfMeasure];
}

class ParsingUser extends Equatable {
  final String tempId; // Internal ID to link assets to this user during import
  final String firstName;
  final String lastName;
  final String email;
  final String employeeId; // Parsed or added
  
  const ParsingUser({
      required this.tempId,
      required this.firstName,
      this.lastName = '',
      this.email = '',
      this.employeeId = '',
  });

  ParsingUser copyWith({
    String? firstName,
    String? lastName,
    String? email,
    String? employeeId,
  }) {
    return ParsingUser(
      tempId: tempId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      email: email ?? this.email,
      employeeId: employeeId ?? this.employeeId,
    );
  }

  @override
  List<Object?> get props => [tempId, firstName, lastName, email, employeeId];
}

class ParsingSection extends Equatable {
  final String name;
  final String? description;
  final String? matchedId; // If matched with existing DB section
  
  const ParsingSection({
    required this.name,
    this.description,
    this.matchedId,
  });

  ParsingSection copyWith({
    String? name,
    String? description,
    String? matchedId,
  }) {
    return ParsingSection(
      name: name ?? this.name,
      description: description ?? this.description,
      matchedId: matchedId ?? this.matchedId,
    );
  }

  @override
  List<Object?> get props => [name, description, matchedId];
}

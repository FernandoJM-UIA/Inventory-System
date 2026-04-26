import 'dart:typed_data';
import 'package:uuid/uuid.dart';

import '../../../../../../features/assets/domain/entities/asset.dart' as dom_asset;
import '../../../../../../features/auth/domain/entities/user.dart';
import '../../../../assets/sections/domain/entities/section.dart';
import '../../../../assets/sections/domain/repositories/section_repository.dart';
import '../../../../../user_management/domain/repositories/user_repository.dart';
import '../../../../../../features/assets/domain/repositories/asset_repository.dart';
import '../../../../../../features/assets/domain/entities/asset_history_log.dart';

import '../datasources/xls_to_csv_converter.dart';
import '../datasources/csv_parser_datasource.dart';
import '../../domain/entities/import_state.dart';
import '../../domain/repositories/import_repository.dart';

class ImportRepositoryImpl implements ImportRepository {
  final XlsToCsvConverter _converter;
  final CsvParserDataSource _csvParser;
  
  final UserRepository _userRepository;
  final SectionRepository _sectionRepository;
  final AssetRepository _assetRepository;

  ImportRepositoryImpl(
    this._converter,
    this._csvParser,
    this._userRepository,
    this._sectionRepository,
    this._assetRepository,
  );

  @override
  Future<ImportResult<ImportSessionState>> parseAndValidateExcel(Uint8List fileBytes) async {
    try {
      // 1. CONVERT XLS -> CSV
      String csvData = await _converter.convertXlsToCsv(fileBytes);
      
      // 2. PARSE CSV (Returns DTOs only)
      var rawState = await _csvParser.parseCsv(csvData);
      
      // 3. FETCH EXISTING DATA
      // EXPLICIT CASTING enforced to prevent Type Mismatch in `orElse`
      var existingUsers = (await _userRepository.getUsers()).cast<User>();
      var existingSections = (await _sectionRepository.getSections()).cast<Section>();
      
      // 4. VALIDATE & MATCH USERS
      List<ImportItem<ParsingUser>> validatedUsers = [];
      for (var importUser in rawState.users) {
         // Match Logic: Firstname Lastname case insensitive
         var match = existingUsers.firstWhere(
            (u) {
               String dbFullName = "${u.firstName} ${u.lastName}";
               // Import "RODRIGO CUEVAS TENANGO" is currently in firstName
               String importFullName = importUser.data.firstName; 
               if (importUser.data.lastName.isNotEmpty) {
                 importFullName += " ${importUser.data.lastName}";
               }
               return dbFullName.toLowerCase() == importFullName.toLowerCase();
            },
            orElse: () => const User(id: '', email: '', firstName: '', lastName: '', role: UserRole.guest) 
         );
         
         if (match.id.isNotEmpty) {
           // Reuse existing
           validatedUsers.add(ImportItem(
             id: importUser.id,
             data: importUser.data.copyWith(
               firstName: match.firstName,
               lastName: match.lastName,
               email: match.email,
               employeeId: match.employeeNumber 
             ),
             isNew: false,
             status: ImportStatus.valid,
             warningMessages: ['User matches existing record: ${match.firstName} ${match.lastName}.']
           ));
         } else {
           // Is New
           List<String> errors = [];
           if (importUser.data.email.isEmpty) {
             errors.add("Email is required for new users.");
           }
           
           validatedUsers.add(importUser.copyWith(
             errorMessages: errors,
             status: errors.isEmpty ? ImportStatus.valid : ImportStatus.pending
           ));
         }
      }
      
      // 5. VALIDATE & MATCH SECTIONS
      List<ImportItem<ParsingSection>> validatedSections = [];
      for (var importSection in rawState.sections) {
          // Strict String-Based Matching
          var match = existingSections.firstWhere(
            (s) => s.name.toLowerCase().trim() == importSection.data.name.toLowerCase().trim(),
            orElse: () => const Section(id: '', name: '') // Return strictly explicit Section
          );
          
          if (match.id.isNotEmpty) {
            // Exists
             validatedSections.add(ImportItem(
               id: importSection.id, 
               data: ParsingSection(
                 name: match.name, 
                 description: match.description, 
                 matchedId: match.id
               ),
               isNew: false,
               status: ImportStatus.valid
             ));
          } else {
            // New Section
             validatedSections.add(importSection.copyWith(
               status: ImportStatus.valid 
             ));
          }
      }
      
      // 6. VALIDATE ASSETS
      
      // Fetch existing assets for duplicate check
      var existingAssets = await _assetRepository.getAssets();
      Set<String> existingUiaNumbers = existingAssets.map((a) => a.uiaNumber.trim().toLowerCase()).toSet();

      List<ImportItem<ParsingAsset>> validatedAssets = [];
      for (var importAsset in rawState.assets) {
         List<String> errors = [];
         List<String> warnings = [];
         ImportStatus status = ImportStatus.pending;
         
         // 6a. Check User Reference
         var linkedUser = validatedUsers.firstWhere((u) => u.id == importAsset.data.assignedUserTempId, orElse: () => 
             ImportItem(id: '', data: const ParsingUser(tempId: '', firstName: 'Unknown'), isNew: false) 
         );
         
         if (linkedUser.id.isEmpty && importAsset.data.assignedUserTempId.isNotEmpty) {
            errors.add("Linked user not found in import session.");
         } else if (linkedUser.errorMessages.isNotEmpty) {
            warnings.add("Assigned user has errors.");
         }
         
         // 6b. Check Section Reference
         var linkedSection = validatedSections.firstWhere(
           (s) => s.data.name.toLowerCase() == importAsset.data.sectionName.toLowerCase(),
           orElse: () => ImportItem(id: '', data: const ParsingSection(name: 'Unknown'), isNew: true)
         );
          if (linkedSection.data.name == 'Unknown') {
            errors.add("Section '${importAsset.data.sectionName}' failed to parse or match.");
         }

         // 6c. Data Checks
         if (importAsset.data.name.isEmpty) errors.add("Asset Name is required.");
         if (importAsset.data.uiaNumber.isEmpty) {
            errors.add("UIA Number is required.");
         } else {
            // Check for duplicate UIA
            if (existingUiaNumbers.contains(importAsset.data.uiaNumber.trim().toLowerCase())) {
               status = ImportStatus.duplicate;
               warnings.add("Asset with UIA '${importAsset.data.uiaNumber}' already exists. Skipping.");
            }
         }
         
         if (status != ImportStatus.duplicate) {
            status = errors.isEmpty ? ImportStatus.valid : ImportStatus.pending;
         }

         validatedAssets.add(importAsset.copyWith(
             errorMessages: errors,
             warningMessages: warnings,
             status: status
         ));
      }
      
      return ImportResult.success(ImportSessionState(
        users: validatedUsers,
        sections: validatedSections,
        assets: validatedAssets
      ));
      
    } catch (e) {
      return ImportResult.failure("Failed to process file: $e");
    }
  }

  @override
  Future<ImportResult<void>> commitImport(ImportSessionState state, String committedByUserId) async {
    try {
      if (state.hasBlockingErrors) {
        return ImportResult.failure("Cannot commit import with blocking errors.");
      }
      
      Map<String, String> sectionNameMap = {};
      
      // 1. Commit Sections
      for (var sectionItem in state.sections) {
         if (sectionItem.isNew && sectionItem.status != ImportStatus.deleted && sectionItem.data.matchedId == null) {
             String newId = const Uuid().v4();
             await _sectionRepository.createSection(Section(
               id: newId, 
               name: sectionItem.data.name, 
               description: sectionItem.data.description,
               isActive: true
             ));
             sectionNameMap[sectionItem.data.name.toLowerCase()] = newId;
         } else {
             if (sectionItem.data.matchedId != null) {
                sectionNameMap[sectionItem.data.name.toLowerCase()] = sectionItem.data.matchedId!;
             }
         }
      }
      
      // 2. Commit Users
      Map<String, String> userTempIdToRealId = {};
      
      for (var userItem in state.users) {
        if (userItem.status == ImportStatus.deleted) continue;
        
        if (userItem.isNew) {
           String newUid = const Uuid().v4();
           await _userRepository.createUser(User(
             id: newUid,
             email: userItem.data.email,
             firstName: userItem.data.firstName, // Use split fields
             lastName: userItem.data.lastName,
             role: UserRole.employee, 
             employeeNumber: userItem.data.employeeId, 
           ));
           userTempIdToRealId[userItem.id] = newUid;
        } else {
            // Existing Match
            var users = await _userRepository.getUsers();
            var match = users.where((u) {
                String dbName = "${u.firstName} ${u.lastName}";
                String importName = userItem.data.firstName;
                if (userItem.data.lastName.isNotEmpty) {
                    importName += " ${userItem.data.lastName}";
                }
                return dbName.toLowerCase() == importName.toLowerCase();
            }).firstOrNull;
            if (match != null) {
              userTempIdToRealId[userItem.id] = match.id;
            }
        }
      }
      
      // 3. Commit Assets & Log History
      List<dom_asset.Asset> assetsToCreate = [];
      List<AssetHistoryLog> logsToCreate = [];

      for (var assetItem in state.assets) {
        if (assetItem.status == ImportStatus.deleted || 
            assetItem.status == ImportStatus.softDeleted || 
            assetItem.status == ImportStatus.duplicate) {
          continue;
        }
        
        String? realSectionId = sectionNameMap[assetItem.data.sectionName.toLowerCase()];
        String? realUserId = userTempIdToRealId[assetItem.data.assignedUserTempId];
        
        if (realSectionId == null || realUserId == null) continue;
        
        String newAssetId = const Uuid().v4();
        
        assetsToCreate.add(dom_asset.Asset(
          id: newAssetId,
          name: assetItem.data.name,
          uiaNumber: assetItem.data.uiaNumber,
          serialNumber: assetItem.data.serialNumber, // Validator will handle optional logic
          sectionId: realSectionId,
          locationId: assetItem.data.location ?? '',
          unitOfMeasureId: assetItem.data.unitOfMeasure,
          assignedUserId: realUserId,
          status: dom_asset.AssetStatus.assigned,
          assignedDate: DateTime.now(),
          imageUrl: '',
          createdAt: DateTime.now(),
          customNotes: 'Imported from Excel',
        ));
        
        logsToCreate.add(AssetHistoryLog(
          id: const Uuid().v4(),
          assetId: newAssetId,
          action: AssetAction.assigned,
          performedByUserId: committedByUserId,
          targetUserId: realUserId,
          timestamp: DateTime.now(),
          notes: 'Initial assignment via Excel Import',
        ));
      }

      if (assetsToCreate.isNotEmpty) {
        await _assetRepository.addAssets(assetsToCreate);
        await _assetRepository.logHistoryBatch(logsToCreate);
      }
      
      return ImportResult.success(null);
      
    } catch (e) {
      return ImportResult.failure("Commit failed: $e");
    }
  }
}

extension IterableExtension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

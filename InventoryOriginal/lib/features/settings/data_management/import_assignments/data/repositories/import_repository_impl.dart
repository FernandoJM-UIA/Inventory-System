import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../../../../core/network/api_client.dart';
import '../datasources/xls_to_csv_converter.dart';
import '../datasources/csv_parser_datasource.dart';
import '../../domain/entities/import_state.dart';
import '../../domain/repositories/import_repository.dart';

class ImportRepositoryImpl implements ImportRepository {
  final XlsToCsvConverter _converter;
  final CsvParserDataSource _csvParser;
  final ApiClient _apiClient;

  ImportRepositoryImpl(
    this._converter,
    this._csvParser,
    this._apiClient,
  );

  @override
  Future<ImportResult<ImportSessionState>> parseAndValidateExcel(Uint8List fileBytes) async {
    try {
      // 1. CONVERT XLS -> CSV (Preserve legacy parser)
      String csvData = await _converter.convertXlsToCsv(fileBytes);
      
      // 2. PARSE CSV (Returns local DTOs using state-machine logic)
      var localState = await _csvParser.parseCsv(csvData);
      
      // 3. NORMALIZE FOR BACKEND
      // Convert flat lists to the nested 'items' structure expected by AssignmentReconciliationService
      Map<String, dynamic> payload = _mapToBackendPayload(localState);

      // 4. POST TO STAGING
      final response = await _apiClient.dio.post('/imports/assignments', data: payload);
      
      if (response.statusCode == 201) {
        final data = response.data['session'];
        return ImportResult.success(_mapFromBackendResponse(data));
      }
      
      return ImportResult.failure("Server returned ${response.statusCode}");
    } on DioException catch (e) {
      return ImportResult.failure(e.response?.data['message'] ?? e.message);
    } catch (e) {
      return ImportResult.failure("Processing error: $e");
    }
  }

  @override
  Future<ImportResult<void>> commitImport(ImportSessionState state, String committedByUserId) async {
    try {
      if (state.sessionId == null) return ImportResult.failure("No session ID found.");

      final response = await _apiClient.dio.post('/imports/assignments/${state.sessionId}/commit');
      
      if (response.statusCode == 200) {
        return ImportResult.success(null);
      }
      
      return ImportResult.failure("Commit failed with status ${response.statusCode}");
    } on DioException catch (e) {
      return ImportResult.failure(e.response?.data['message'] ?? e.message);
    } catch (e) {
      return ImportResult.failure("Commit error: $e");
    }
  }

  @override
  Future<ImportResult<ImportSessionState>> patchDraftSession(ImportSessionState state) async {
    try {
      if (state.sessionId == null) return ImportResult.failure("No session ID found.");

      Map<String, dynamic> payload = {
        'reconciled_data': _mapToReconciledData(state)
      };

      final response = await _apiClient.dio.patch('/imports/assignments/${state.sessionId}', data: payload);
      
      if (response.statusCode == 200) {
        final data = response.data['session'];
        return ImportResult.success(_mapFromBackendResponse(data));
      }
      
      return ImportResult.failure("Failed to sync draft.");
    } on DioException catch (e) {
      return ImportResult.failure(e.response?.data['message'] ?? e.message);
    } catch (e) {
      return ImportResult.failure("Sync error: $e");
    }
  }

  // --- Mapping Helpers ---

  Map<String, dynamic> _mapToBackendPayload(ImportSessionState state) {
    List<Map<String, dynamic>> items = [];

    for (var userItem in state.users) {
      final user = userItem.data;
      final userAssets = state.assets.where((a) => a.data.assignedUserTempId == user.tempId).toList();

      items.add({
        'employee_name': "${user.firstName} ${user.lastName}".trim(),
        'employee_number': user.employeeId,
        'email': user.email,
        'department': user.departmentName ?? '', 
        'assets': userAssets.map((a) => {
          'uia_number': a.data.uiaNumber,
          'description': a.data.name,
          'category': a.data.categoryName,
          'location': a.data.location,
          'serial_number': a.data.serialNumber,
          'unit_of_measure': a.data.unitOfMeasure,
        }).toList(),
      });
    }

    return {'items': items};
  }

  /// Maps the backend's nested reconciled_data back to the 3-tab flat state used by the UI.
  /// PRESERVES metadata and IDs to prevent data loss on subsequent PATCHes.
  ImportSessionState _mapFromBackendResponse(Map<String, dynamic> session) {
    final String sessionId = session['id'];
    final List reconciledData = session['reconciled_data'];

    List<ImportItem<ParsingUser>> users = [];
    List<ImportItem<ParsingAsset>> assets = [];
    Set<String> categories = {};

    for (var group in reconciledData) {
      final u = group['user'];
      // ARCHITECTURAL FIX: Use a stable ID that doesn't depend on list order
      // Prefer Database UUID > Employee Number > Existing Temp ID > Generated ID
      final String userTempId = u['id']?.toString() ?? 
                                u['employee_number']?.toString() ?? 
                                u['temp_id']?.toString() ?? 
                                'user_${users.length}';
      
      users.add(ImportItem(
        id: userTempId,
        isNew: u['is_new'] ?? false,
        status: (u['errors'] as List).isNotEmpty ? ImportStatus.invalid : ImportStatus.valid,
        errorMessages: (u['errors'] as List).cast<String>(),
        warningMessages: (u['warnings'] as List).cast<String>(),
        data: ParsingUser(
          tempId: userTempId,
          firstName: u['name'],
          email: u['email'] ?? '',
          employeeId: u['employee_number'] ?? '',
          id: u['id'],
          departmentId: u['department_id'],
          departmentName: u['department_name'],
        ),
      ));

      for (var a in group['assets']) {
        if (a['category_name'] != null) categories.add(a['category_name']);

        assets.add(ImportItem(
          id: a['uia_number'],
          isNew: a['is_new'] ?? false,
          status: a['is_duplicate'] == true ? ImportStatus.duplicate : 
                  ((a['errors'] as List).isNotEmpty ? ImportStatus.invalid : ImportStatus.valid),
          errorMessages: (a['errors'] as List).cast<String>(),
          warningMessages: (a['warnings'] as List).cast<String>(),
          data: ParsingAsset(
            name: a['description'] ?? '',
            uiaNumber: a['uia_number'] ?? '',
            serialNumber: a['serial_number'] ?? '',
            categoryName: a['category_name'] ?? 'Unknown',
            assignedUserTempId: userTempId,
            location: a['location_name'],
            unitOfMeasure: a['unit_name'] ?? 'piece',
            categoryId: a['category_id'],
            locationId: a['location_id'],
            unitId: a['unit_id'],
            existingAssetId: a['existing_asset_id'],
            isDuplicate: a['is_duplicate'] ?? false,
          ),
        ));
      }
    }

    return ImportSessionState(
      sessionId: sessionId,
      users: users,
      assets: assets,
      categories: categories.map((c) => ImportItem(
        id: c, 
        data: ParsingCategory(name: c), 
        isNew: true, 
        status: ImportStatus.valid
      )).toList(),
    );
  }

  /// Converts the current UI state back to the backend's reconciled_data format for PATCHing.
  /// RE-INJECTS metadata and IDs to ensure session integrity.
  List<Map<String, dynamic>> _mapToReconciledData(ImportSessionState state) {
    List<Map<String, dynamic>> reconciled = [];
    Set<String> processedAssetUias = {};

    for (var userItem in state.users) {
      if (userItem.status == ImportStatus.deleted || userItem.status == ImportStatus.softDeleted) continue;

      final user = userItem.data;
      final userAssets = state.assets.where((a) => 
        a.data.assignedUserTempId == user.tempId && 
        a.status != ImportStatus.deleted && 
        a.status != ImportStatus.softDeleted
      ).toList();

      for (var a in userAssets) {
        processedAssetUias.add(a.data.uiaNumber);
      }

      reconciled.add({
        'user': {
          'id': user.id, // Preserve matched ID
          'name': user.firstName,
          'email': user.email,
          'employee_number': user.employeeId,
          'department_id': user.departmentId,
          'department_name': user.departmentName,
          'temp_id': user.tempId, // Send temp_id back for stability
          'is_new': userItem.isNew,
          'errors': userItem.errorMessages,
          'warnings': userItem.warningMessages,
        },
        'assets': userAssets.map((a) => {
          'description': a.data.name,
          'uia_number': a.data.uiaNumber,
          'serial_number': a.data.serialNumber,
          'category_name': a.data.categoryName,
          'category_id': a.data.categoryId,
          'location_name': a.data.location,
          'location_id': a.data.locationId,
          'unit_name': a.data.unitOfMeasure,
          'unit_id': a.data.unitId,
          'is_new': a.isNew,
          'existing_asset_id': a.data.existingAssetId,
          'is_duplicate': a.data.isDuplicate,
          'errors': a.errorMessages,
          'warnings': a.warningMessages,
        }).toList(),
      });
    }

    // ARCHITECTURAL GUARD: Ensure no assets are lost even if user link is broken
    final orphanedAssets = state.assets.where((a) => 
      !processedAssetUias.contains(a.data.uiaNumber) &&
      a.status != ImportStatus.deleted && 
      a.status != ImportStatus.softDeleted
    ).toList();

    if (orphanedAssets.isNotEmpty) {
      reconciled.add({
        'user': {
          'name': 'Orphaned Assets',
          'email': 'system@orphans.local',
          'is_new': true,
          'errors': ['This group was created automatically for assets without a valid user assignment.'],
        },
        'assets': orphanedAssets.map((a) => {
          'description': a.data.name,
          'uia_number': a.data.uiaNumber,
          'serial_number': a.data.serialNumber,
          'category_name': a.data.categoryName,
          'location_name': a.data.location,
          'unit_name': a.data.unitOfMeasure,
          'is_new': a.isNew,
          'errors': a.errorMessages,
        }).toList(),
      });
    }

    return reconciled;
  }
}

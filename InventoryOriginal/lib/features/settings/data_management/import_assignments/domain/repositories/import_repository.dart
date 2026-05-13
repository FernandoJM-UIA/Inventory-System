import 'dart:typed_data';
import '../entities/import_state.dart';

/// Simple Result wrapper to avoid dartz dependency
class ImportResult<T> {
  final T? data;
  final String? error;

  ImportResult.success(this.data) : error = null;
  ImportResult.failure(this.error) : data = null;

  bool get isSuccess => error == null;
}

abstract class ImportRepository {
  Future<ImportResult<ImportSessionState>> parseAndValidateExcel(Uint8List fileBytes);
  Future<ImportResult<void>> commitImport(ImportSessionState state, String committedByUserId);
  Future<ImportResult<ImportSessionState>> patchDraftSession(ImportSessionState state);
}

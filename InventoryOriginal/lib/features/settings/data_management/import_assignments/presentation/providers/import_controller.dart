import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/import_state.dart';
import '../../domain/repositories/import_repository.dart';

// Providers for dependencies
import 'import_providers.dart';
import '../../../../../../features/auth/presentation/controllers/auth_controller.dart'; 
import '../../../../../../features/auth/presentation/providers/auth_providers.dart';


import '../../../../../../features/assets/presentation/controllers/asset_controller.dart';
import '../../../../../../features/assets/presentation/providers/asset_providers.dart';

final importControllerProvider = StateNotifierProvider<ImportController, AsyncValue<ImportSessionState>>((ref) {
  final repo = ref.read(importRepositoryProvider);
  final authState = ref.watch(authControllerProvider);
  final assetController = ref.read(assetControllerProvider.notifier);
  return ImportController(repo, authState, assetController);
});

class ImportController extends StateNotifier<AsyncValue<ImportSessionState>> {
  final ImportRepository _repository;
  final AuthState _authState;
  final AssetController _assetController;
  
  ImportController(this._repository, this._authState, this._assetController) : super(const AsyncData(ImportSessionState()));
  
  Future<void> loadFile(Uint8List bytes) async {
    state = const AsyncLoading();
    final result = await _repository.parseAndValidateExcel(bytes);
    if (result.isSuccess && result.data != null) {
      state = AsyncData(result.data!);
    } else {
      state = AsyncError(result.error ?? "Unknown error", StackTrace.current);
    }
  }
  
  // Update User Details
  void updateUser(String tempId, ParsingUser updatedData) {
    final currentState = state.value;
    if (currentState == null) return;
    
    List<ImportItem<ParsingUser>> newUsers = currentState.users.map((u) {
      if (u.id == tempId) {
        // Run specific validation for this field
        List<String> errors = [];
         if (u.isNew && updatedData.email.isEmpty) errors.add("Email is required.");
         
        return u.copyWith(
          data: updatedData,
          errorMessages: errors,
          status: errors.isEmpty ? ImportStatus.valid : u.status
        );
      }
      return u;
    }).toList();
    
    state = AsyncData(currentState.copyWith(users: newUsers));
  }
  
  // Update Asset Details
  void updateAsset(String tempId, ParsingAsset updatedData) {
    final currentState = state.value;
    if (currentState == null) return;
    
    List<ImportItem<ParsingAsset>> newAssets = currentState.assets.map((a) {
      if (a.id == tempId) {
          List<String> errors = [];
          if (updatedData.name.isEmpty) errors.add("Name is required");
          if (updatedData.uiaNumber.isEmpty) errors.add("UIA is required");
          
          return a.copyWith(
            data: updatedData,
            errorMessages: errors,
            status: errors.isEmpty ? ImportStatus.valid : a.status
          );
      }
      return a;
    }).toList();
    
    state = AsyncData(currentState.copyWith(assets: newAssets));
  }
  
  // Soft Delete
  void deleteAsset(String tempId) {
     final currentState = state.value;
    if (currentState == null) return;
    
    List<ImportItem<ParsingAsset>> newAssets = currentState.assets.map((a) {
      if (a.id == tempId) {
        return a.copyWith(status: ImportStatus.softDeleted);
      }
      return a;
    }).toList();
    
    state = AsyncData(currentState.copyWith(assets: newAssets));
  }
  
    // Undo Delete
  void undoDeleteAsset(String tempId) {
     final currentState = state.value;
    if (currentState == null) return;
    
    List<ImportItem<ParsingAsset>> newAssets = currentState.assets.map((a) {
      if (a.id == tempId) {
        return a.copyWith(status: ImportStatus.pending); 
      }
      return a;
    }).toList();
    
    state = AsyncData(currentState.copyWith(assets: newAssets));
  }
  
  Future<String?> commit() async {
    final currentState = state.value;
    if (currentState == null) return "No state to commit";
    
    String userId = '';
    if (_authState is AuthAuthenticated) {
      userId = _authState.user.id;
    }
    
    if (userId.isEmpty) {
        return "You must be logged in to commit imports.";
    }
    
    // Check blocking errors locally first to avoid unnecessary async call if obvious
    if (currentState.hasBlockingErrors) {
       return "Please resolve all errors (highlighted in red) before committing.";
    }
    
    // NOTE: We do NOT set state = AsyncLoading() here to prevent the UI from rebuilding 
    // and losing the current view. The UI (PreviewScreen) handles the loading overlay.
    
    final result = await _repository.commitImport(currentState, userId);
    
    if (result.isSuccess) {
      // Trigger refresh of main asset list
      await _assetController.loadAssets();
      return null; // Success
    } else {
      return result.error ?? "Unknown commit error";
    }
  }
}

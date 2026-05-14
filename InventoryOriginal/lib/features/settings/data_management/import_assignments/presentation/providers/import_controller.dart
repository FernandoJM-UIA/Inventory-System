import 'dart:typed_data';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/import_state.dart';
import '../../domain/repositories/import_repository.dart';

// Providers for dependencies
import 'import_providers.dart';
import '../../../../../../features/auth/presentation/controllers/auth_controller.dart'; 
import '../../../../../../features/auth/presentation/providers/auth_providers.dart';

import '../../../../../../features/assets/presentation/providers/asset_providers.dart';
import '../../../../../../features/user_management/presentation/providers/user_providers.dart';
import '../../../../../../features/dashboard/presentation/controllers/dashboard_controller_provider.dart';
import '../../../../../../features/settings/assets/categories/presentation/providers/asset_category_providers.dart';
import '../../../../../../features/settings/assets/locations/presentation/providers/location_providers.dart';
import '../../../../../../features/settings/assets/units/presentation/providers/unit_providers.dart';

final importControllerProvider = StateNotifierProvider<ImportController, AsyncValue<ImportSessionState>>((ref) {
  final repo = ref.read(importRepositoryProvider);
  return ImportController(repo, ref);
});

class ImportController extends StateNotifier<AsyncValue<ImportSessionState>> {
  final ImportRepository _repository;
  final Ref _ref;
  Timer? _syncTimer;
  
  ImportController(this._repository, this._ref) : super(const AsyncData(ImportSessionState()));

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }
  
  Future<void> loadFile(Uint8List bytes) async {
    state = const AsyncLoading();
    final result = await _repository.parseAndValidateExcel(bytes);
    if (result.isSuccess && result.data != null) {
      state = AsyncData(result.data!);
    } else {
      state = AsyncError(result.error ?? "Unknown error", StackTrace.current);
    }
  }

  /// Syncs the local state with the backend draft session with debounce.
  Future<void> syncDraft() async {
    _syncTimer?.cancel();
    final completer = Completer<void>();
    _syncTimer = Timer(const Duration(seconds: 1), () async {
      try {
        final currentState = state.value;
        if (currentState == null || currentState.sessionId == null) {
          completer.complete();
          return;
        }
        
        final result = await _repository.patchDraftSession(currentState);
        if (result.isSuccess && result.data != null) {
          state = AsyncData(result.data!);
        }
      } finally {
        completer.complete();
      }
    });
    return completer.future;
  }
  
  // Update User Details
  void updateUser(String tempId, ParsingUser updatedData) {
    final currentState = state.value;
    if (currentState == null) return;
    
    List<ImportItem<ParsingUser>> newUsers = currentState.users.map((u) {
      if (u.id == tempId) {
        return u.copyWith(data: updatedData);
      }
      return u;
    }).toList();
    
    state = AsyncData(currentState.copyWith(users: newUsers));
    syncDraft();
  }
  
  // Update Asset Details
  void updateAsset(String tempId, ParsingAsset updatedData) {
    final currentState = state.value;
    if (currentState == null) return;
    
    List<ImportItem<ParsingAsset>> newAssets = currentState.assets.map((a) {
      if (a.id == tempId) {
          return a.copyWith(data: updatedData);
      }
      return a;
    }).toList();
    
    state = AsyncData(currentState.copyWith(assets: newAssets));
    syncDraft();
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
    syncDraft();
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
    syncDraft();
  }
  
  Future<String?> commit() async {
    // 1. Ensure latest state is synced
    if (_syncTimer?.isActive ?? false) {
      _syncTimer?.cancel();
      final currentState = state.value;
      if (currentState != null) {
        await _repository.patchDraftSession(currentState);
      }
    }

    final currentState = state.value;
    if (currentState == null) return "No state to commit";
    
    final authState = _ref.read(authControllerProvider);
    String userId = 'system';
    if (authState is AuthAuthenticated) {
      userId = authState.user.id;
    }
    
    final result = await _repository.commitImport(currentState, userId);
    
    if (result.isSuccess) {
      // 1. Invalidate affected providers to force fresh data fetch
      _ref.invalidate(assetControllerProvider);
      _ref.invalidate(userControllerProvider);
      _ref.invalidate(dashboardControllerProvider);
      _ref.invalidate(assetCategoryListControllerProvider);
      _ref.invalidate(locationListControllerProvider);
      _ref.invalidate(unitListControllerProvider);
      
      // 2. Clear import state
      state = const AsyncData(ImportSessionState());
      
      return null; // Success
    } else {
      return result.error ?? "Unknown commit error";
    }
  }
}

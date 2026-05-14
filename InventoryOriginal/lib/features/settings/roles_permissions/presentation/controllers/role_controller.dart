import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/role_repository.dart';
import '../providers/role_providers.dart';
import '../../../../../core/presentation/services/notification_service.dart';

class RoleController extends StateNotifier<AsyncValue<void>> {
  final RoleRepository repository;
  final Ref ref;

  RoleController(this.repository, this.ref) : super(const AsyncValue.data(null));

  Future<void> updateRolePermissions(String id, List<String> permissions) async {
    state = const AsyncValue.loading();
    try {
      await repository.updateRole(id, permissions: permissions);
      ref.invalidate(roleListProvider);
      ref.invalidate(roleDetailProvider(id));
      state = const AsyncValue.data(null);
      ref.read(notificationServiceProvider).success('Role permissions updated successfully');
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      ref.read(notificationServiceProvider).error('Failed to update role permissions');
    }
  }

  Future<void> createRole(String name, List<String> permissions) async {
    state = const AsyncValue.loading();
    try {
      await repository.createRole(name, permissions);
      ref.invalidate(roleListProvider);
      state = const AsyncValue.data(null);
      ref.read(notificationServiceProvider).success('Role created successfully');
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      ref.read(notificationServiceProvider).error('Failed to create role');
    }
  }

  Future<void> deleteRole(String id) async {
    state = const AsyncValue.loading();
    try {
      await repository.deleteRole(id);
      ref.invalidate(roleListProvider);
      state = const AsyncValue.data(null);
      ref.read(notificationServiceProvider).success('Role deleted successfully');
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      ref.read(notificationServiceProvider).error('Failed to delete role');
    }
  }
}

final roleControllerProvider = StateNotifierProvider<RoleController, AsyncValue<void>>((ref) {
  final repository = ref.watch(roleRepositoryProvider);
  return RoleController(repository, ref);
});

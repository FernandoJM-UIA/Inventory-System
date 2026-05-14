import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/providers/network_providers.dart';
import '../../data/datasources/role_remote_data_source.dart';
import '../../data/repositories/role_repository_impl.dart';
import '../../domain/repositories/role_repository.dart';
import '../../domain/entities/user_override.dart';

final roleDataSourceProvider = Provider<RoleRemoteDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return RoleRemoteDataSource(apiClient);
});

final roleRepositoryProvider = Provider<RoleRepository>((ref) {
  final dataSource = ref.watch(roleDataSourceProvider);
  return RoleRepositoryImpl(dataSource);
});

final permissionListProvider = FutureProvider((ref) async {
  final repository = ref.watch(roleRepositoryProvider);
  return repository.getAllPermissions();
});

final roleListProvider = FutureProvider((ref) async {
  final repository = ref.watch(roleRepositoryProvider);
  return repository.getRoles();
});

final roleDetailProvider = FutureProvider.family((ref, String id) async {
  final repository = ref.watch(roleRepositoryProvider);
  return repository.getRoleById(id);
});

final userPermissionsProvider = FutureProvider.family<UserPermissions, String>((ref, userId) async {
  final repository = ref.watch(roleRepositoryProvider);
  return repository.getUserPermissions(userId);
});

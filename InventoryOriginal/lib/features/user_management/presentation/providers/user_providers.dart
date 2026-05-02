import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/user_management/domain/repositories/user_repository.dart';
import 'package:inventory_ibero/features/user_management/data/repositories/user_repository_impl.dart';
import 'package:inventory_ibero/features/user_management/data/datasources/user_datasource.dart';
import 'package:inventory_ibero/features/user_management/data/datasources/user_api_datasource.dart';
import '../../../../core/providers/network_providers.dart';
import '../controllers/user_controller.dart';
import '../../../auth/domain/entities/user.dart';

final userDataSourceProvider = Provider<UserDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return UserApiDataSource(apiClient);
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl(ref.watch(userDataSourceProvider));
});

final userControllerProvider = StateNotifierProvider<UserController, UserState>((ref) {
  return UserController(ref.watch(userRepositoryProvider));
});

final userProvider = FutureProvider.family<User?, String>((ref, userId) async {
  final repository = ref.watch(userRepositoryProvider);
  return repository.getUserById(userId);
});

final usersProvider = FutureProvider<List<User>>((ref) async {
  final repository = ref.watch(userRepositoryProvider);
  return repository.getUsers();
});

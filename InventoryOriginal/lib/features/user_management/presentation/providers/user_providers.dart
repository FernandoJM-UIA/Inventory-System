import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/user_management/domain/repositories/user_repository.dart';
import 'package:inventory_ibero/features/user_management/data/repositories/user_repository_impl.dart';
import 'package:inventory_ibero/features/user_management/data/datasources/user_datasource.dart';
import 'package:inventory_ibero/features/user_management/data/datasources/user_local_datasource.dart';
import '../../../../core/providers/storage_providers.dart';
import '../controllers/user_controller.dart';
import '../../../auth/domain/entities/user.dart';

final userDataSourceProvider = Provider<UserDataSource>((ref) {
  final storage = ref.watch(localStorageServiceProvider);
  return UserLocalDataSource(storage);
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

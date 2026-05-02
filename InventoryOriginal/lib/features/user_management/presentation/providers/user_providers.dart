import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/features/user_management/domain/repositories/user_repository.dart';
import 'package:inventory_ibero/features/user_management/data/repositories/user_repository_impl.dart';
import 'package:inventory_ibero/features/user_management/data/datasources/user_datasource.dart';
import 'package:inventory_ibero/features/user_management/data/datasources/user_api_datasource.dart';
import '../../../../core/providers/network_providers.dart';
import '../controllers/user_controller.dart';
import '../../../auth/domain/entities/user.dart';
import 'package:inventory_ibero/features/users/data/datasources/user_history_api_datasource.dart';
import 'package:inventory_ibero/features/users/domain/repositories/user_history_repository.dart';
import 'package:inventory_ibero/features/users/data/repositories/user_history_repository_impl.dart';
import 'package:inventory_ibero/features/user_management/presentation/controllers/user_details_controller.dart';
import 'package:inventory_ibero/features/assets/presentation/providers/asset_providers.dart';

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

// User History Providers
final userHistoryDataSourceProvider = Provider<UserHistoryDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return UserHistoryApiDataSource(apiClient);
});

final userHistoryRepositoryProvider = Provider<UserHistoryRepository>((ref) {
  return UserHistoryRepositoryImpl(ref.watch(userHistoryDataSourceProvider));
});

// User Details Controller
final userDetailsControllerProvider = StateNotifierProvider.family<UserDetailsController, UserDetailsState, String>((ref, userId) {
  // We need assetRepositoryProvider. We'll import it at the top.
  final assetRepository = ref.watch(assetRepositoryProvider);
  final historyRepository = ref.watch(userHistoryRepositoryProvider);
  return UserDetailsController(assetRepository, historyRepository);
});

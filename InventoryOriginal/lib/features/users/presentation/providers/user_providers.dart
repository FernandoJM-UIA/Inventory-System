import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/providers/network_providers.dart';
import '../../data/datasources/user_api_datasource.dart';
import '../../data/repositories/user_repository_impl.dart';
import '../../domain/repositories/user_repository.dart';
import '../controllers/user_controller.dart';

final userDataSourceProvider = Provider<UserDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return UserApiDataSource(apiClient);
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  final dataSource = ref.watch(userDataSourceProvider);
  return UserRepositoryImpl(dataSource);
});

final userControllerProvider = StateNotifierProvider<UserController, UserState>((ref) {
  final repository = ref.watch(userRepositoryProvider);
  return UserController(repository);
});

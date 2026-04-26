import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inventory_ibero/core/providers/storage_providers.dart';
import 'package:inventory_ibero/core/providers/network_providers.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/datasources/auth_api_datasource.dart';
import '../../data/datasources/auth_mock_datasource.dart';
import '../controllers/auth_controller.dart';

// Set this to false to switch to real API integration
const bool _useMock = false;

final authDataSourceProvider = Provider<AuthDataSource>((ref) {
  if (_useMock) {
    // We would need to handle dependencies if we still wanted to use mock
    // But for now we focus on the integration
    throw UnimplementedError('Mock datasource integration with new interface pending');
  }
  return AuthApiDataSource(ref.watch(apiClientProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    ref.watch(authDataSourceProvider),
    ref.watch(tokenStorageProvider),
  );
});

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref.watch(authRepositoryProvider));
});

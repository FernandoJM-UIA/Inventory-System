import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/network_providers.dart';
import '../../data/datasources/dashboard_api_datasource.dart';
import '../../data/repositories/dashboard_repository_impl.dart';
import '../../domain/repositories/dashboard_repository.dart';
import 'dashboard_controller.dart';
import 'dashboard_state.dart';

final dashboardApiDataSourceProvider = Provider<DashboardApiDataSource>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return DashboardApiDataSource(apiClient);
});

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final dataSource = ref.watch(dashboardApiDataSourceProvider);
  return DashboardRepositoryImpl(dataSource);
});

final dashboardControllerProvider =
    StateNotifierProvider<DashboardController, DashboardState>((ref) {
  final repository = ref.watch(dashboardRepositoryProvider);
  return DashboardController(repository);
});

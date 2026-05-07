import 'package:equatable/equatable.dart';
import '../../domain/entities/dashboard_overview.dart';

class DashboardState extends Equatable {
  final int totalAssets;
  final int assignedAssets;
  final int availableAssets;
  final int maintenanceAssets;
  final int lostAssets;
  final int totalUsers;
  final int operationsToday;
  final bool isLoading;
  final String? errorMessage;

  const DashboardState({
    this.totalAssets = 0,
    this.assignedAssets = 0,
    this.availableAssets = 0,
    this.maintenanceAssets = 0,
    this.lostAssets = 0,
    this.totalUsers = 0,
    this.operationsToday = 0,
    this.isLoading = true,
    this.errorMessage,
  });

  factory DashboardState.fromOverview(DashboardOverview overview) {
    return DashboardState(
      totalAssets: overview.totalAssets,
      assignedAssets: overview.assignedAssets,
      availableAssets: overview.availableAssets,
      maintenanceAssets: overview.maintenanceAssets,
      lostAssets: overview.lostAssets,
      totalUsers: overview.totalUsers,
      operationsToday: overview.operationsToday,
      isLoading: false,
    );
  }

  DashboardState copyWith({
    int? totalAssets,
    int? assignedAssets,
    int? availableAssets,
    int? maintenanceAssets,
    int? lostAssets,
    int? totalUsers,
    int? operationsToday,
    bool? isLoading,
    String? errorMessage,
  }) {
    return DashboardState(
      totalAssets: totalAssets ?? this.totalAssets,
      assignedAssets: assignedAssets ?? this.assignedAssets,
      availableAssets: availableAssets ?? this.availableAssets,
      maintenanceAssets: maintenanceAssets ?? this.maintenanceAssets,
      lostAssets: lostAssets ?? this.lostAssets,
      totalUsers: totalUsers ?? this.totalUsers,
      operationsToday: operationsToday ?? this.operationsToday,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        totalAssets,
        assignedAssets,
        availableAssets,
        maintenanceAssets,
        lostAssets,
        totalUsers,
        operationsToday,
        isLoading,
        errorMessage,
      ];
}

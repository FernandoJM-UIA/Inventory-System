import '../../domain/entities/dashboard_overview.dart';

class DashboardOverviewModel extends DashboardOverview {
  const DashboardOverviewModel({
    required int totalAssets,
    required int assignedAssets,
    required int availableAssets,
    required int maintenanceAssets,
    required int lostAssets,
    required int totalUsers,
    required int operationsToday,
  }) : super(
          totalAssets: totalAssets,
          assignedAssets: assignedAssets,
          availableAssets: availableAssets,
          maintenanceAssets: maintenanceAssets,
          lostAssets: lostAssets,
          totalUsers: totalUsers,
          operationsToday: operationsToday,
        );

  factory DashboardOverviewModel.fromJson(Map<String, dynamic> json) {
    return DashboardOverviewModel(
      totalAssets: (json['total_assets'] as num?)?.toInt() ?? 0,
      assignedAssets: (json['assigned_assets'] as num?)?.toInt() ?? 0,
      availableAssets: (json['available_assets'] as num?)?.toInt() ?? 0,
      maintenanceAssets: (json['maintenance_assets'] as num?)?.toInt() ?? 0,
      lostAssets: (json['lost_assets'] as num?)?.toInt() ?? 0,
      totalUsers: (json['total_users'] as num?)?.toInt() ?? 0,
      operationsToday: (json['operations_today'] as num?)?.toInt() ?? 0,
    );
  }
}

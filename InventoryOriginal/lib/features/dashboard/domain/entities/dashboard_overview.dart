class DashboardOverview {
  final int totalAssets;
  final int assignedAssets;
  final int availableAssets;
  final int maintenanceAssets;
  final int lostAssets;
  final int totalUsers;
  final int operationsToday;

  const DashboardOverview({
    required this.totalAssets,
    required this.assignedAssets,
    required this.availableAssets,
    required this.maintenanceAssets,
    required this.lostAssets,
    required this.totalUsers,
    required this.operationsToday,
  });

  static const empty = DashboardOverview(
    totalAssets: 0,
    assignedAssets: 0,
    availableAssets: 0,
    maintenanceAssets: 0,
    lostAssets: 0,
    totalUsers: 0,
    operationsToday: 0,
  );
}

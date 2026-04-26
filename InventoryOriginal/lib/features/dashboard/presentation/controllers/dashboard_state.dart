import 'package:equatable/equatable.dart';

class DashboardState extends Equatable {
  final int totalAssets;
  final int assignedAssets;
  final int availableAssets;
  final int maintenanceAssets;
  final bool isLoading;

  const DashboardState({
    this.totalAssets = 0,
    this.assignedAssets = 0,
    this.availableAssets = 0,
    this.maintenanceAssets = 0,
    this.isLoading = true,
  });

  DashboardState copyWith({
    int? totalAssets,
    int? assignedAssets,
    int? availableAssets,
    int? maintenanceAssets,
    bool? isLoading,
  }) {
    return DashboardState(
      totalAssets: totalAssets ?? this.totalAssets,
      assignedAssets: assignedAssets ?? this.assignedAssets,
      availableAssets: availableAssets ?? this.availableAssets,
      maintenanceAssets: maintenanceAssets ?? this.maintenanceAssets,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [
        totalAssets,
        assignedAssets,
        availableAssets,
        maintenanceAssets,
        isLoading,
      ];
}

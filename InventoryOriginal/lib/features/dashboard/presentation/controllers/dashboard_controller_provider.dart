import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dashboard_controller.dart';
import 'dashboard_state.dart';

final dashboardControllerProvider =
StateNotifierProvider<DashboardController, DashboardState>((ref) {
  return DashboardController(ref);
});

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/dashboard_repository.dart';
import './dashboard_state.dart';

class DashboardController extends StateNotifier<DashboardState> {
  final DashboardRepository _repository;

  DashboardController(this._repository) : super(const DashboardState()) {
    loadOverview();
  }

  Future<void> loadOverview() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final overview = await _repository.getOverview();
      state = DashboardState.fromOverview(overview);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load dashboard metrics.',
      );
    }
  }
}

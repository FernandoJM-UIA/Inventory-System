import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response_handler.dart';
import '../models/dashboard_overview_model.dart';
import '../../../assets/data/models/asset_history_log_model.dart';

class DashboardApiDataSource {
  final ApiClient _apiClient;

  DashboardApiDataSource(this._apiClient);

  Future<DashboardOverviewModel> getOverview() async {
    final response = await _apiClient.dio.get('/dashboard/overview');
    final data = ApiResponseHandler.unwrap(response.data);
    return DashboardOverviewModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<AssetHistoryLogModel>> getRecentActivity({int limit = 10}) async {
    final response = await _apiClient.dio.get(
      '/dashboard/activity',
      queryParameters: {'limit': limit},
    );
    final unwrapped = ApiResponseHandler.unwrap(response.data);
    final List items = unwrapped is List ? unwrapped : [];
    return items
        .map((json) => AssetHistoryLogModel.fromJson(json as Map<String, dynamic>))
        .toList();
  }
}

import '../../../../data/datasources/remote/api_client.dart';
import '../models/admin_dashboard_model.dart';

class AdminRepository {
  final ApiClient apiClient;

  AdminRepository({required this.apiClient});

  Future<AdminDashboardModel> getDashboardData({String? projectId}) async {
    try {
      final response = await apiClient.getAdminDashboard(projectId);
      if (response['status'] == true || response['status'] == 'success' || response['success'] == true) {
        return AdminDashboardModel.fromJson(response['data']);
      }
      throw Exception(response['message'] ?? 'Failed to load dashboard data');
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> exportBusinessMisData() async {
    try {
      final response = await apiClient.exportBusinessMisData();
      if (response is Map &&
          (response['status'] == true ||
              response['status'] == 'success' ||
              response['success'] == true)) {
        return response['data'];
      }
      if (response is Map) {
        throw Exception(
          response['message'] ?? 'Failed to export Business MIS data',
        );
      }
      throw Exception('Invalid response format');
    } catch (e) {
      rethrow;
    }
  }
}
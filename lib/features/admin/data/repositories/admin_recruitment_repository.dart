import '../../../../data/datasources/remote/api_client.dart';

class AdminRecruitmentRepository {
  final ApiClient apiClient;

  AdminRecruitmentRepository({required this.apiClient});

  Future<dynamic> getTeamTree({String? leaderId}) async {
    try {
      final response = await apiClient.getTeamTree(leaderId);
      if (response['status']) {
        return response['data'];
      }
      throw Exception(response['message'] ?? 'Failed to load team tree');
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> getDashboard({String? leaderId}) async {
    try {
      final response = await apiClient.getRecruitmentDashboard(leaderId);
      if (response['status']) {
        return response['data'];
      }
      throw Exception(response['message'] ?? 'Failed to load dashboard');
    } catch (e) {
      rethrow;
    }
  }

  Future<List<dynamic>> getAllAdvisors({String? status}) async {
    try {
      final response = await apiClient.getAllAdvisors(status);
      if (response is Map &&
          (response['status'] == true || response['status'] == 'success')) {
        return (response['data'] as List<dynamic>?) ?? [];
      }
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<List<dynamic>> exportRecruitmentData() async {
    try {
      final response = await apiClient.exportRecruitmentData();
      if (response is Map &&
          (response['status'] == true || response['status'] == 'success')) {
        return (response['data'] as List<dynamic>?) ?? [];
      }
      throw Exception(
        (response is Map ? response['message']?.toString() : null) ??
            'Failed to export recruitment data',
      );
    } catch (e) {
      rethrow;
    }
  }
}

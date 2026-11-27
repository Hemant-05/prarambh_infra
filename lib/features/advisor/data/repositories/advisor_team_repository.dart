import '../../../../data/datasources/remote/api_client.dart';
import '../models/advisor_team_model.dart';
import '../models/advisor_performance_model.dart';
import '../models/team_activity_model.dart';

class AdvisorTeamRepository {
  final ApiClient apiClient;

  AdvisorTeamRepository({required this.apiClient});

  Future<AdvisorTeamNode> getTeamTree(String leaderId) async {
    if (leaderId.trim().isEmpty) {
      throw ArgumentError.value(
        leaderId,
        'leaderId',
        'A signed-in advisor is required',
      );
    }
    try {
      final response = await apiClient.getTeamTree(leaderId);
      if (response['status'] == true || response['status'] == 'success') {
        final data = response['data'];

        late final AdvisorTeamNode tree;
        if (data is List && data.isNotEmpty) {
          tree = AdvisorTeamNode.fromJson(
            Map<String, dynamic>.from(data.first as Map),
          );
        } else if (data is Map<String, dynamic>) {
          tree = AdvisorTeamNode.fromJson(data);
        } else {
          throw Exception('Invalid data format received from API');
        }

        // The server must scope this endpoint to the authenticated advisor.
        // Rejecting a mismatched root prevents an unscoped response from being
        // displayed as the advisor's team by this client.
        if (tree.id != leaderId) {
          throw Exception(
            'Team data was returned outside the authorized scope.',
          );
        }
        return tree;
      }
      throw Exception(response['message'] ?? 'Failed to load team tree');
    } catch (e) {
      rethrow;
    }
  }

  Future<AdvisorPerformanceModel> getAdvisorPerformance(
    String advisorId,
  ) async {
    try {
      final response = await apiClient.getAdvisorTeam(advisorId);
      if (response['status'] == true || response['status'] == 'success') {
        return AdvisorPerformanceModel.fromJson(response['data']);
      }
      throw Exception(
        response['message'] ?? 'Failed to load advisor performance',
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<TeamActivityModel> getTeamActivity(
    String advisorCode, {
    int? month,
    int? year,
  }) async {
    try {
      final response = await apiClient.getTeamActivity(
        advisorCode,
        month,
        year,
      );
      if (response['status'] == true || response['status'] == 'success') {
        return TeamActivityModel.fromJson(response['data']);
      }
      throw Exception(response['message'] ?? 'Failed to load team activity');
    } catch (e) {
      rethrow;
    }
  }
}

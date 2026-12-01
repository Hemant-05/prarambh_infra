import '../../../../data/datasources/remote/api_client.dart';
import '../models/admin_achievement_model.dart';

class AdminAchievementRepository {
  final ApiClient apiClient;

  AdminAchievementRepository({required this.apiClient});

  Future<List<AdminAchievementModel>> getAllAchievements() async {
    try {
      final response = await apiClient.getAllAchievements();
      if (response is Map &&
          (response['status'] == true || response['status'] == 'success')) {
        final List data = (response['data'] as List?) ?? [];
        return data
            .whereType<Map>()
            .map(
              (item) => AdminAchievementModel.fromJson(
                Map<String, dynamic>.from(item),
              ),
            )
            .toList();
      }
      throw Exception(
        (response is Map ? response['message']?.toString() : null) ??
            'Failed to load achievements',
      );
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> addAchievement(Map<String, dynamic> body) async {
    try {
      final response = await apiClient.addAchievement(body);
      if (response is Map &&
          (response['status'] == true || response['status'] == 'success')) {
        return true;
      }
      throw Exception(
        (response is Map ? response['message']?.toString() : null) ??
            'Failed to add achievement',
      );
    } catch (e) {
      rethrow;
    }
  }
}

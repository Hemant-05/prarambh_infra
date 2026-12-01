import '../../../../data/datasources/remote/api_client.dart';
import '../models/advisor_income_model.dart';

class AdvisorIncomeRepository {
  final ApiClient apiClient;

  AdvisorIncomeRepository({required this.apiClient});

  Future<AdvisorIncomeModel> getAdvisorIncome(
    String advisorCode, {
    int? projectId,
    int? month,
    int? year,
    String? status,
  }) async {
    try {
      final response = await apiClient.getAdvisorIncome(
        advisorCode,
        projectId: projectId,
        month: month,
        year: year,
        status: status,
      );
      if (response['status'] == true) {
        return AdvisorIncomeModel.fromJson(response['data']);
      }
      throw Exception(response['message'] ?? 'Failed to load advisor income');
    } catch (e) {
      rethrow;
    }
  }
}

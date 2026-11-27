import 'package:flutter/material.dart';
import 'package:prarambh_infra/core/providers/error_handler_mixin.dart';
import '../../data/models/team_models.dart';
import '../../data/repositories/admin_team_repository.dart';
import 'package:prarambh_infra/core/utils/ui_helper.dart';

class AdminTeamProvider extends ChangeNotifier with ErrorHandlerMixin {
  final AdminTeamRepository repository;
  AdminTeamProvider({required this.repository});

  AdvisorNode? _teamTree; // Strongly typed mapped model
  BrokerProfileModel? _selectedProfile;
  bool _isExportingIncome = false;
  String? _exportError;

  AdvisorNode? get teamTree => _teamTree;
  BrokerProfileModel? get selectedProfile => _selectedProfile;
  bool get isExportingIncome => _isExportingIncome;
  String? get exportError => _exportError;

  Future<void> fetchTeam() async {
    setLoading(true);
    setError(null);
    try {
      final dataResponse = await repository.getTeamHierarchy();
      if (dataResponse is List) {
        // Map the array into a structured Root Node containing the entire network
        _teamTree = AdvisorNode(
          id: 'root',
          name: 'Admin Dashboard',
          role: 'Headquarters',
          code: 'Prarambh Infra',
          avatarUrl: '',
          createdAt: '',
          children: dataResponse
              .whereType<Map<String, dynamic>>()
              .map((e) => AdvisorNode.fromJson(e))
              .toList(),
        );
      } else if (dataResponse is Map<String, dynamic>) {
        _teamTree = AdvisorNode.fromJson(dataResponse);
      } else {
        _teamTree = null; // Ensuring no malformed data is used
      }
    } catch (e) {
      debugPrint('Fetch Team Error: $e');
      setError(UIHelper.summarizeError(e.toString()));
      _teamTree = null;
    } finally {
      setLoading(false);
    }
  }

  Future<void> fetchProfile(String advisorId) async {
    setLoading(true);
    setError(null);
    try {
      _selectedProfile = await repository.getBrokerProfile(advisorId);
    } catch (e) {
      debugPrint('Fetch Profile Error: $e');
      setError(UIHelper.summarizeError(e.toString()));
      _selectedProfile = null;
    } finally {
      setLoading(false);
    }
  }

  Future<void> fetchProfileByCode(String code) async {
    setLoading(true);
    setError(null);
    try {
      _selectedProfile = await repository.getBrokerProfileByCode(code);
    } catch (e) {
      debugPrint('Fetch Profile By Code Error: $e');
      setError(UIHelper.summarizeError(e.toString()));
      _selectedProfile = null;
    } finally {
      setLoading(false);
    }
  }

  Future<bool> updateAdvisorStatus(
    String advisorId,
    String status,
    String reason,
  ) async {
    setLoading(true);
    setError(null);
    try {
      final success = await repository.updateAdvisorStatus(
        advisorId,
        status,
        reason,
      );
      if (success && _selectedProfile != null) {
        // Re-fetch to get updated data
        await fetchProfile(advisorId);
      }
      setLoading(false);
      return success;
    } catch (e) {
      debugPrint('Update Status Error: $e');
      setError(UIHelper.summarizeError(e.toString()));
      setLoading(false);
      return false;
    }
  }

  Future<bool> updateAdvisorType(String advisorId, String advisorType) async {
    setLoading(true);
    setError(null);
    try {
      final success = await repository.updateAdvisorType(
        advisorId,
        advisorType,
      );
      if (success) {
        // Re-fetch to get updated data
        await fetchProfile(advisorId);
      }
      setLoading(false);
      return success;
    } catch (e) {
      debugPrint('Update Advisor Type Error: $e');
      setError(UIHelper.summarizeError(e.toString()));
      setLoading(false);
      return false;
    }
  }

  Future<List<dynamic>?> fetchExportAdvisorIncomeData({
    String? advisorCode,
  }) async {
    _isExportingIncome = true;
    _exportError = null;
    notifyListeners();

    try {
      final records = await repository.exportAdvisorIncomeData(
        advisorCode: advisorCode,
      );
      _isExportingIncome = false;
      notifyListeners();
      return records;
    } catch (e) {
      _exportError = UIHelper.summarizeError(e.toString());
      _isExportingIncome = false;
      notifyListeners();
      return null;
    }
  }
}

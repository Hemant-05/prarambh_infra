import 'package:flutter/material.dart';
import 'package:prarambh_infra/core/providers/error_handler_mixin.dart';
import '../../data/models/recruitment_model.dart';
import '../../data/repositories/admin_recruitment_repository.dart';
import 'package:prarambh_infra/core/utils/ui_helper.dart';

class AdminRecruitmentProvider extends ChangeNotifier with ErrorHandlerMixin {
  final AdminRecruitmentRepository repository;

  AdminRecruitmentProvider({required this.repository});

  RecruitmentDashboardModel? _dashboardData;
  List<RecruitedPersonModel> _currentRecruits = [];
  bool _isLoadingDetail = false;
  bool _isExporting = false;

  String? _exportError;

  RecruitmentDashboardModel? get dashboardData => _dashboardData;
  List<RecruitedPersonModel> get currentRecruits => _currentRecruits;
  bool get isLoadingDetail => _isLoadingDetail;
  bool get isExporting => _isExporting;
  String? get exportError => _exportError;
  set isLoadingDetail(bool value) {
    _isLoadingDetail = value;
    notifyListeners();
  }

  Future<void> fetchDashboard() async {
    setLoading(true);
    setError(null);
    try {
      final results = await Future.wait([
        repository.getDashboard(),
        repository.getAllAdvisors(),
        repository.getAllAdvisors(status: 'Active'),
        repository.getAllAdvisors(status: 'Pending'),
        repository.getAllAdvisors(status: 'Reviewing'),
        repository.getAllAdvisors(status: 'Inactive'),
        repository.getAllAdvisors(status: 'Suspended'),
        repository.exportRecruitmentData().catchError((_) => <dynamic>[]),
      ]);
      final rawDashboard = results[0] as Map<String, dynamic>;
      final rawAllAdvisors = <dynamic>[
        ...(results[1] as List<dynamic>),
        ...(results[2] as List<dynamic>),
        ...(results[3] as List<dynamic>),
        ...(results[4] as List<dynamic>),
        ...(results[5] as List<dynamic>),
        ...(results[6] as List<dynamic>),
        ...(results[7] as List<dynamic>),
      ];
      _dashboardData = RecruitmentDashboardModel.fromJson(
        rawDashboard,
        allAdvisorsJson: rawAllAdvisors,
      );
    } catch (e) {
      debugPrint('Fetch Dashboard Error: $e');
      setError(UIHelper.summarizeError(e.toString()));
      _dashboardData = null;
    } finally {
      setLoading(false);
    }
  }

  Future<void> fetchRecruitsForAdvisor(String advisorId) async {
    isLoadingDetail = true;
    setError(null);
    try {
      // Using the team tree endpoint to get the specific recruits under this advisor
      final data = await repository.getTeamTree(leaderId: advisorId);
      if (data is List) {
        _currentRecruits = data
            .map((e) => RecruitedPersonModel.fromJson(e))
            .where((m) =>
                m.advisorCode.toLowerCase() != 'admin001' &&
                m.designation.toLowerCase() != 'admin')
            .toList();
      } else if (data != null && data['children'] != null) {
        _currentRecruits = (data['children'] as List)
            .map((e) => RecruitedPersonModel.fromJson(e))
            .where((m) =>
                m.advisorCode.toLowerCase() != 'admin001' &&
                m.designation.toLowerCase() != 'admin')
            .toList();
      }
    } catch (e) {
      debugPrint('Fetch Recruits Error: $e');
      setError(UIHelper.summarizeError(e.toString()));
      _currentRecruits = [];
    } finally {
      isLoadingDetail = false;
    }
  }

  Future<List<dynamic>?> fetchExportRecruitmentData() async {
    _isExporting = true;
    _exportError = null;
    notifyListeners();
    try {
      return await repository.exportRecruitmentData();
    } catch (e) {
      debugPrint('Export Recruitment Data Error: $e');
      _exportError = UIHelper.summarizeError(e.toString());
      return null;
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }
}
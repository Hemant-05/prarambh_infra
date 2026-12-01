import 'package:flutter/material.dart';
import 'package:prarambh_infra/core/utils/ui_helper.dart';
import '../../data/models/sales_analytics_model.dart';
import '../../data/repositories/admin_analytics_repository.dart';

class AdminAnalyticsProvider extends ChangeNotifier {
  final AdminAnalyticsRepository repository;

  AdminAnalyticsProvider({required this.repository});

  SalesAnalyticsModel? _analyticsData;
  List<dynamic> _advisorIncomeRecords = [];
  bool _isLoading = false;
  bool _isLoadingAdvisorIncome = false;
  bool _isExporting = false;
  bool _isExportingAdvisorIncome = false;
  String? _errorMessage;
  String? _exportError;
  String? _advisorIncomeError;

  SalesAnalyticsModel? get analyticsData => _analyticsData;
  List<dynamic> get advisorIncomeRecords => _advisorIncomeRecords;
  bool get isLoading => _isLoading;
  bool get isLoadingAdvisorIncome => _isLoadingAdvisorIncome;
  bool get isExporting => _isExporting;
  bool get isExportingAdvisorIncome => _isExportingAdvisorIncome;
  String? get errorMessage => _errorMessage;
  String? get exportError => _exportError;
  String? get advisorIncomeError => _advisorIncomeError;

  Future<void> fetchSalesAnalytics({
    String? projectId,
    int? month,
    int? year,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _analyticsData = await repository.getSalesAnalytics(
        projectId: projectId,
        month: month,
        year: year,
      );
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<dynamic>?> fetchExportBusinessAnalysisData() async {
    _isExporting = true;
    _exportError = null;
    notifyListeners();
    try {
      return await repository.exportBusinessAnalysisData();
    } catch (e) {
      debugPrint('Export Business Analysis Error: $e');
      _exportError = UIHelper.summarizeError(e.toString());
      return null;
    } finally {
      _isExporting = false;
      notifyListeners();
    }
  }

  Future<void> fetchAdvisorIncomeList() async {
    _isLoadingAdvisorIncome = true;
    _advisorIncomeError = null;
    notifyListeners();

    try {
      _advisorIncomeRecords = await repository.exportAdvisorIncomeData();
    } catch (e) {
      debugPrint('Fetch Advisor Income Error: $e');
      _advisorIncomeError = UIHelper.summarizeError(e.toString());
    } finally {
      _isLoadingAdvisorIncome = false;
      notifyListeners();
    }
  }

  Future<List<dynamic>?> fetchExportAdvisorIncomeData() async {
    _isExportingAdvisorIncome = true;
    _exportError = null;
    notifyListeners();

    try {
      final records = await repository.exportAdvisorIncomeData();
      _advisorIncomeRecords = records;
      return records;
    } catch (e) {
      debugPrint('Export Advisor Income Error: $e');
      _exportError = UIHelper.summarizeError(e.toString());
      return null;
    } finally {
      _isExportingAdvisorIncome = false;
      notifyListeners();
    }
  }
}

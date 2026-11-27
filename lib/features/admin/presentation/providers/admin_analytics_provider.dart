import 'package:flutter/material.dart';
import 'package:prarambh_infra/core/utils/ui_helper.dart';
import '../../data/models/sales_analytics_model.dart';
import '../../data/repositories/admin_analytics_repository.dart';

class AdminAnalyticsProvider extends ChangeNotifier {
  final AdminAnalyticsRepository repository;

  AdminAnalyticsProvider({required this.repository});

  SalesAnalyticsModel? _analyticsData;
  bool _isLoading = false;
  bool _isExporting = false;
  String? _errorMessage;
  String? _exportError;

  SalesAnalyticsModel? get analyticsData => _analyticsData;
  bool get isLoading => _isLoading;
  bool get isExporting => _isExporting;
  String? get errorMessage => _errorMessage;
  String? get exportError => _exportError;

  Future<void> fetchSalesAnalytics({String? projectId}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _analyticsData = await repository.getSalesAnalytics(projectId: projectId);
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
}

import 'package:flutter/material.dart';
import 'package:prarambh_infra/core/utils/ui_helper.dart';
import '../../data/models/admin_achievement_model.dart';
import '../../data/repositories/admin_achievement_repository.dart';

class AdminAchievementProvider extends ChangeNotifier {
  final AdminAchievementRepository repository;

  AdminAchievementProvider({required this.repository});

  List<AdminAchievementModel> _achievements = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _saveError;

  List<AdminAchievementModel> get achievements => _achievements;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get saveError => _saveError;

  Future<void> fetchAllAchievements() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _achievements = await repository.getAllAchievements();
    } catch (e) {
      debugPrint('Fetch All Achievements Error: $e');
      _errorMessage = UIHelper.summarizeError(e.toString());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addAchievement({
    required String advisorCode,
    required String title,
    String? type,
    String? description,
    required String timeOfAchievement,
  }) async {
    _isSaving = true;
    _saveError = null;
    notifyListeners();

    try {
      final payload = <String, dynamic>{
        'advisor_code': advisorCode,
        'title': title,
        'time_of_achievement': timeOfAchievement,
        if (type != null && type.trim().isNotEmpty) 'type': type.trim(),
        if (description != null && description.trim().isNotEmpty)
          'description': description.trim(),
      };
      final success = await repository.addAchievement(payload);
      if (success) {
        await fetchAllAchievements();
      }
      return success;
    } catch (e) {
      debugPrint('Add Achievement Error: $e');
      _saveError = UIHelper.summarizeError(e.toString());
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}

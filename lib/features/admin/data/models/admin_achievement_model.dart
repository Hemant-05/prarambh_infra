import 'package:intl/intl.dart';

class AdminAchievementModel {
  final int id;
  final int advisorId;
  final String title;
  final String? type;
  final String? description;
  final String timeOfAchievement;
  final String createdAt;
  final String advisorCode;
  final String profileUrl;
  final String fullName;

  const AdminAchievementModel({
    required this.id,
    required this.advisorId,
    required this.title,
    this.type,
    this.description,
    required this.timeOfAchievement,
    required this.createdAt,
    required this.advisorCode,
    required this.profileUrl,
    required this.fullName,
  });

  factory AdminAchievementModel.fromJson(Map<String, dynamic> json) {
    const String baseUrl = 'https://workiees.com/';
    String rawProfile = (json['profile_url'] ?? json['profile_photo'] ?? '')
        .toString()
        .trim();
    String resolvedProfile = '';
    if (rawProfile.isNotEmpty) {
      resolvedProfile = rawProfile.startsWith('http')
          ? rawProfile
          : baseUrl +
                (rawProfile.startsWith('/')
                    ? rawProfile.substring(1)
                    : rawProfile);
    }

    int parseInt(dynamic val) =>
        (num.tryParse(val?.toString() ?? '') ?? 0).toInt();

    return AdminAchievementModel(
      id: parseInt(json['id']),
      advisorId: parseInt(json['advisor_id']),
      title: json['title']?.toString().trim() ?? 'Achievement',
      type: json['type']?.toString().trim(),
      description: json['description']?.toString().trim(),
      timeOfAchievement: json['time_of_achievement']?.toString().trim() ?? '',
      createdAt: json['created_at']?.toString().trim() ?? '',
      advisorCode:
          (json['Advisor_code'] ?? json['advisor_code'] ?? '').toString().trim(),
      profileUrl: resolvedProfile,
      fullName: (json['full_name'] ?? json['name'] ?? 'Unknown Advisor')
          .toString()
          .trim(),
    );
  }

  String get initials {
    final parts = fullName
        .trim()
        .split(' ')
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length > 1) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  String get formattedDateTime {
    final raw = timeOfAchievement.isNotEmpty ? timeOfAchievement : createdAt;
    if (raw.isEmpty) return 'N/A';
    try {
      final dt = DateTime.parse(raw);
      return DateFormat('dd MMM yyyy • hh:mm a').format(dt);
    } catch (_) {
      return raw;
    }
  }
}

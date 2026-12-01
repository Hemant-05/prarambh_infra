class RecruitmentDashboardModel {
  final int totalRecruits;
  final int activeRecruits;
  final int pendingApprovals;
  final int reviewing;
  final int inactiveOrSuspended;
  final List<RecruitedPersonModel> recentApplications;

  RecruitmentDashboardModel({
    required this.totalRecruits, required this.activeRecruits,
    required this.pendingApprovals, required this.reviewing,
    required this.inactiveOrSuspended,
    required this.recentApplications,
  });

  factory RecruitmentDashboardModel.fromJson(
    Map<String, dynamic> json, {
    List<dynamic>? allAdvisorsJson,
  }) {
    int parseStat(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is double) return val.toInt();
      return int.tryParse(val.toString()) ?? 0;
    }

    int total = parseStat(json['metrics']?['total_recruits']);
    int active = parseStat(json['metrics']?['active_recruits']);

    bool isNonAdmin(RecruitedPersonModel m) =>
        m.advisorCode.toLowerCase() != 'admin001' &&
        m.designation.toLowerCase() != 'admin';

    final recentApps = (json['recent_applications'] as List<dynamic>?)
            ?.map((e) => RecruitedPersonModel.fromJson(e))
            .where(isNonAdmin)
            .toList() ??
        [];

    final Map<String, RecruitedPersonModel> byKey = {};
    for (final item in recentApps) {
      final key = item.id.isNotEmpty ? item.id : item.advisorCode;
      byKey[key] = item;
    }

    if (allAdvisorsJson != null && allAdvisorsJson.isNotEmpty) {
      for (final raw in allAdvisorsJson) {
        if (raw is Map) {
          final person = RecruitedPersonModel.fromJson(
            Map<String, dynamic>.from(raw),
          );
          if (!isNonAdmin(person)) continue;
          final key = person.id.isNotEmpty
              ? person.id
              : (person.advisorCode.isNotEmpty
                    ? person.advisorCode
                    : '${person.name}_${person.email}');
          // Prefer full record from /recruitment/dashboard or /advisor/all
          byKey.putIfAbsent(key, () => person);
        }
      }
    }

    final mergedApps = byKey.values.toList()
      ..sort((a, b) {
        final dateCompare = b.joinedDate.compareTo(a.joinedDate);
        if (dateCompare != 0) return dateCompare;
        final idA = int.tryParse(a.id) ?? 0;
        final idB = int.tryParse(b.id) ?? 0;
        return idB.compareTo(idA);
      });

    int reviewingCount = parseStat(
      json['metrics']?['reviewing'] ?? json['metrics']?['reviewing_approvals'],
    );
    if (reviewingCount == 0) {
      reviewingCount =
          mergedApps.where((m) => m.status.toLowerCase() == 'reviewing').length;
    }

    int terminatedCount = parseStat(
      json['metrics']?['inactive_or_suspended'] ?? json['metrics']?['terminated'],
    );
    if (terminatedCount == 0) {
      terminatedCount = mergedApps.where((m) {
        final s = m.status.toLowerCase();
        return s == 'suspended' || s == 'inactive' || s == 'terminated';
      }).length;
    }

    // Subtract 1 from total and active to exclude Admin
    return RecruitmentDashboardModel(
      totalRecruits: total > 0 ? total - 1 : 0,
      activeRecruits: active > 0 ? active - 1 : 0,
      pendingApprovals: parseStat(json['metrics']?['pending_approvals']),
      reviewing: reviewingCount,
      inactiveOrSuspended: terminatedCount,
      recentApplications: mergedApps,
    );
  }
}

class RecruiterModel {
  final String id;
  final String name;
  final String joinedDate;
  final int recruitCount;
  final String initials;

  RecruiterModel({
    required this.id, required this.name, required this.joinedDate,
    required this.recruitCount, required this.initials,
  });

  factory RecruiterModel.fromJson(Map<String, dynamic> json) => RecruiterModel(
    id: json['id']?.toString() ?? '',
    name: json['name'] ?? '',
    joinedDate: json['joined_date'] ?? '',
    recruitCount: json['recruit_count'] ?? 0,
    initials: json['initials'] ?? '',
  );
}

class RecruitedPersonModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String designation;
  final String advisorCode;
  final String joinedDate;
  final String status;
  final String initials;

  RecruitedPersonModel({
    required this.id, required this.name, required this.email,
    required this.phone, required this.designation,
    required this.advisorCode, required this.joinedDate,
    required this.status, required this.initials,
  });

  factory RecruitedPersonModel.fromJson(Map<String, dynamic> json) {
    String n = json['name'] ?? json['full_name'] ?? 'Unknown User';
    String computedInitials = json['initials'] ?? '';
    if (computedInitials.isEmpty && n.trim().isNotEmpty) {
      computedInitials = n.trim().split(' ').map((e) => e.isNotEmpty ? e[0].toUpperCase() : '').take(2).join();
    }
    return RecruitedPersonModel(
      id: json['id']?.toString() ?? '',
      name: n,
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      designation: json['designation']?.toString() ?? 'Advisor',
      advisorCode:
          (json['Advisor_code'] ?? json['advisor_code'] ?? '').toString(),
      joinedDate:
          (json['joined_date'] ??
                  json['created_at']?.toString().split(' ').first.split('T').first ??
                  '')
              .toString(),
      status: json['status']?.toString() ?? 'Pending',
      initials: computedInitials,
    );
  }
}
class AdvisorIncomeModel {
  final IncomeSummary summary;
  final List<MonthlyCommission> monthlyCommission;
  final List<ProjectWiseCommission> projectWiseCommission;
  final List<IncomeTransaction> transactions;

  AdvisorIncomeModel({
    required this.summary,
    this.monthlyCommission = const [],
    this.projectWiseCommission = const [],
    required this.transactions,
  });

  factory AdvisorIncomeModel.fromJson(Map<String, dynamic> json) {
    final summaryData = json['summary'] ?? {};
    final List monthlyList = json['monthly_commission'] ?? [];
    final List projectWiseList = json['project_wise_commission'] ?? [];
    final List transactionsList = json['transactions'] ?? [];

    return AdvisorIncomeModel(
      summary: IncomeSummary.fromJson(
        summaryData is Map ? Map<String, dynamic>.from(summaryData) : {},
      ),
      monthlyCommission: monthlyList
          .whereType<Map>()
          .map((e) => MonthlyCommission.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      projectWiseCommission: projectWiseList
          .whereType<Map>()
          .map(
            (e) => ProjectWiseCommission.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(),
      transactions: transactionsList
          .whereType<Map>()
          .map((e) => IncomeTransaction.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class MonthlyCommission {
  final String monthKey;
  final String month;
  final int monthNum;
  final int year;
  final double totalCommission;
  final double earnedCommission;
  final double pendingCommission;
  final int installmentsCount;

  MonthlyCommission({
    required this.monthKey,
    required this.month,
    required this.monthNum,
    required this.year,
    required this.totalCommission,
    required this.earnedCommission,
    required this.pendingCommission,
    required this.installmentsCount,
  });

  factory MonthlyCommission.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic val) =>
        (num.tryParse(val?.toString() ?? '') ?? 0).toInt();
    double parseDouble(dynamic val) =>
        double.tryParse(val?.toString() ?? '') ?? 0.0;

    return MonthlyCommission(
      monthKey: json['month_key']?.toString() ?? '',
      month: json['month']?.toString() ?? '',
      monthNum: parseInt(json['month_num']),
      year: parseInt(json['year']),
      totalCommission: parseDouble(json['total_commission']),
      earnedCommission: parseDouble(json['earned_commission']),
      pendingCommission: parseDouble(json['pending_commission']),
      installmentsCount: parseInt(json['installments_count']),
    );
  }
}

class ProjectWiseCommission {
  final int projectId;
  final String projectName;
  final double totalCommission;
  final double earnedCommission;
  final double pendingCommission;
  final int installmentsCount;

  ProjectWiseCommission({
    required this.projectId,
    required this.projectName,
    required this.totalCommission,
    required this.earnedCommission,
    required this.pendingCommission,
    required this.installmentsCount,
  });

  factory ProjectWiseCommission.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic val) =>
        (num.tryParse(val?.toString() ?? '') ?? 0).toInt();
    double parseDouble(dynamic val) =>
        double.tryParse(val?.toString() ?? '') ?? 0.0;

    return ProjectWiseCommission(
      projectId: parseInt(json['project_id']),
      projectName: json['project_name']?.toString().trim() ?? 'Unknown Project',
      totalCommission: parseDouble(json['total_commission']),
      earnedCommission: parseDouble(json['earned_commission']),
      pendingCommission: parseDouble(json['pending_commission']),
      installmentsCount: parseInt(json['installments_count']),
    );
  }
}

class IncomeSummary {
  final double totalGross;
  final double totalEarned;
  final double totalPending;

  IncomeSummary({
    required this.totalGross,
    required this.totalEarned,
    required this.totalPending,
  });

  factory IncomeSummary.fromJson(Map<String, dynamic> json) {
    return IncomeSummary(
      totalGross: double.tryParse(json['total_gross'].toString()) ?? 0.0,
      totalEarned: double.tryParse(json['total_earned'].toString()) ?? 0.0,
      totalPending: double.tryParse(json['total_pending'].toString()) ?? 0.0,
    );
  }
}

class IncomeTransaction {
  final int incomeId;
  final int dealId;
  final int? projectId;
  final int totalSqft;
  final double commissionPerSqft;
  final double totalCommission;
  final double installmentCommission;
  final int installmentIndex;
  final int totalInstallments;
  final String status;
  final String installmentDate;
  final String projectName;
  final String unitNumber;
  final String? clientName;
  final String formattedDate;
  final double gross;
  final double net;
  final double slab;
  final double emiPercentage;

  IncomeTransaction({
    required this.incomeId,
    required this.dealId,
    this.projectId,
    required this.totalSqft,
    required this.commissionPerSqft,
    required this.totalCommission,
    required this.installmentCommission,
    required this.installmentIndex,
    required this.totalInstallments,
    required this.status,
    required this.installmentDate,
    required this.projectName,
    required this.unitNumber,
    this.clientName,
    required this.formattedDate,
    required this.gross,
    required this.net,
    required this.slab,
    required this.emiPercentage,
  });

  factory IncomeTransaction.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic val, {int fallback = 0}) =>
        (num.tryParse(val?.toString() ?? '') ?? fallback).toInt();

    double parseDouble(dynamic val) =>
        double.tryParse(val?.toString() ?? '') ?? 0.0;

    return IncomeTransaction(
      incomeId: parseInt(json['income_id']),
      dealId: parseInt(json['deal_id']),
      projectId: json['project_id'] != null
          ? (num.tryParse(json['project_id'].toString())?.toInt())
          : null,
      totalSqft: parseInt(json['total_sqft']),
      commissionPerSqft: parseDouble(json['commission_per_sqft']),
      totalCommission: parseDouble(json['total_commission']),
      installmentCommission: parseDouble(json['installment_commission']),
      installmentIndex: parseInt(json['installment_index'], fallback: 1),
      totalInstallments: parseInt(json['total_installments'], fallback: 1),
      status: json['status']?.toString() ?? 'Pending',
      installmentDate: json['installment_date']?.toString() ?? '',
      projectName: json['project_name']?.toString() ?? 'Unknown Project',
      unitNumber: json['unit_number']?.toString() ?? 'N/A',
      clientName: json['client_name']?.toString(),
      formattedDate: json['formatted_date']?.toString() ?? '',
      gross: parseDouble(json['gross']),
      net: parseDouble(json['net']),
      slab: parseDouble(json['slab']),
      emiPercentage: parseDouble(json['emi_percentage']),
    );
  }
}

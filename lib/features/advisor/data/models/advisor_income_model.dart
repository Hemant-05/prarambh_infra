class AdvisorIncomeModel {
  final IncomeSummary summary;
  final List<IncomeTransaction> transactions;

  AdvisorIncomeModel({
    required this.summary,
    required this.transactions,
  });

  factory AdvisorIncomeModel.fromJson(Map<String, dynamic> json) {
    final summaryData = json['summary'] ?? {};
    final List transactionsList = json['transactions'] ?? [];

    return AdvisorIncomeModel(
      summary: IncomeSummary.fromJson(summaryData),
      transactions: transactionsList
          .map((e) => IncomeTransaction.fromJson(e))
          .toList(),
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

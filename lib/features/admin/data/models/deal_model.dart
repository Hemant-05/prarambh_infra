import 'dart:convert';

class DealModel {
  final int id;
  final String clientName;
  final String clientNumber;
  final String advisorCode;
  final String clientEmail;
  final String clientAdharFront;
  final String clientAdharBack;
  final String clientPanFront;
  final String clientPanBack;
  final int propertyId;
  final int unitId;
  final String stage;
  final int leadId;
  final bool isResale;
  final List<dynamic> notes;
  final String dealStatus;
  final String? tokenAmount;
  final String? tokenPaymentMode;
  final String? tokenDate;
  final dynamic paymentPlan;
  final String? paymentAmount;
  final String paymentStatus;
  final String createdAt;
  final String updatedAt;
  final List<dynamic> propertyDocs;
  final List<dynamic> installments;

  // New fields for direct property info
  final String? projectName;
  final String? unitNumber;
  final String? towerName;

  DealModel({
    required this.id, required this.clientName, required this.clientNumber,
    required this.advisorCode,
    required this.unitId,
    required this.clientEmail, required this.clientAdharFront, required this.clientAdharBack,
    required this.clientPanFront, required this.clientPanBack, required this.propertyId,
    required this.stage, required this.leadId,
    required this.isResale, required this.notes, required this.dealStatus,
    this.tokenAmount, this.tokenPaymentMode, this.tokenDate,
    required this.propertyDocs, this.paymentPlan, required this.installments,
    this.paymentAmount, required this.paymentStatus, required this.createdAt,
    required this.updatedAt,
    this.projectName, this.unitNumber, this.towerName,
  });

  factory DealModel.fromJson(Map<String, dynamic> json) {
    const String baseUrl = "https://workiees.com/";

    String sanitizeUrl(dynamic url) {
      if (url == null || url.toString().isEmpty) return '';
      String sUrl = url.toString();
      if (sUrl.startsWith('http')) return sUrl;
      return baseUrl + (sUrl.startsWith('/') ? sUrl.substring(1) : sUrl);
    }

    // Safely parse the documents array and separate any misplaced installment items
    List<dynamic> parseJsonList(dynamic value) {
      if (value is List) return value;
      if (value is String) {
        try {
          final decoded = jsonDecode(value);
          if (decoded is List) return decoded;
        } catch (_) {}
      }
      return [];
    }

    bool isInstallmentEntry(dynamic item) =>
        item is Map &&
        item.containsKey('amount') &&
        (item.containsKey('date') || item.containsKey('due_date')) &&
        !item.containsKey('url') &&
        !item.containsKey('title');

    List<dynamic> rawDocs = parseJsonList(json['property_docs']);
    List<dynamic> parsedDocs = rawDocs
        .where((doc) => doc is Map && !isInstallmentEntry(doc))
        .map((doc) {
          String url = sanitizeUrl(doc['url']);
          return {'title': doc['title'], 'url': url};
        })
        .toList();

    List<dynamic> parsedInstallments = parseJsonList(json['installments']);
    if (parsedInstallments.isEmpty) {
      final misplaced = rawDocs.where(isInstallmentEntry).toList();
      if (misplaced.isNotEmpty) {
        parsedInstallments = misplaced;
      }
    }

    return DealModel(
      id: json['id'] ?? 0,
      clientName: json['client_name']?.toString() ?? '',
      clientNumber: json['client_number']?.toString() ?? '',
      advisorCode: json['advisor_code']?.toString() ?? '',
      clientEmail: json['client_email']?.toString() ?? '',
      clientAdharFront: sanitizeUrl(json['client_adhar_front']),
      clientAdharBack: sanitizeUrl(json['client_adhar_back']),
      clientPanFront: sanitizeUrl(json['client_pan_front']),
      clientPanBack: sanitizeUrl(json['client_pan_back']),
      propertyId: json['property_id'] != null ? int.tryParse(json['property_id'].toString()) ?? 0 : 0,
      unitId: json['unit_id'] != null ? int.tryParse(json['unit_id'].toString()) ?? 0 : 0,
      stage: json['stage']?.toString() ?? '',
      leadId: json['lead_id'] != null ? int.tryParse(json['lead_id'].toString()) ?? 0 : 0,
      isResale: json['is_resale'] == 1 || json['is_resale'] == '1',
      notes: parseJsonList(json['notes']),
      dealStatus: json['deal_status']?.toString() ?? 'not verified',
      tokenAmount: json['token_amount']?.toString(),
      tokenPaymentMode: json['token_payment_mode']?.toString(),
      tokenDate: json['token_date']?.toString(),
      propertyDocs: parsedDocs,
      paymentPlan: json['payment_plan'],
      installments: parsedInstallments,
      paymentAmount: json['payment_amount']?.toString(),
      paymentStatus: json['payment_status']?.toString() ?? 'Pending',
      createdAt: json['created_at']?.toString() ?? '',
      updatedAt: json['updated_at']?.toString() ?? '',
      projectName: json['project_name']?.toString(),
      unitNumber: json['unit_number']?.toString(),
      towerName: json['tower_name']?.toString(),
    );
  }
}

class LeadModel {
  final String id;
  final String clientName;
  final String clientNumber;
  final String advisorCode;
  final String source;
  final String clientAge;
  final String clientOccupation;
  final String leadCategory;   // A, B, C
  final String leadPotential;  // Hot, Warm, Cold
  final String clientAddress;
  final String ownsHouse;
  final String annualIncome;
  final bool keyDecisionMaker; // 1 or 0 -> Yes/No
  final bool isPriority;
  final String siteVisitPhoto;
  final double? siteVisitLatitude;
  final double? siteVisitLongitude;
  final String siteVisitDatetime;
  final String stage;
  final int propertyId; // Project ID
  final int unitId;     // Unit ID
  final String callOutCome;
  final String reason;
  final String notes;
  final String reminder;
  final String meetingPoint;
  final int communicationAttempt;
  final String createdAt;
  final String updatedAt;
  final String description;
  final String advisorName;

  LeadModel({
    required this.id, required this.clientName, required this.clientNumber,
    required this.advisorCode, required this.source, required this.clientAge,
    required this.clientOccupation, required this.leadCategory, required this.leadPotential,
    required this.clientAddress, required this.ownsHouse, required this.annualIncome,
    required this.keyDecisionMaker, required this.isPriority, required this.siteVisitPhoto,
    this.siteVisitLatitude, this.siteVisitLongitude, this.siteVisitDatetime = '',
    required this.stage, required this.propertyId, required this.unitId, required this.callOutCome,
    required this.reason, required this.notes, required this.reminder,
    required this.meetingPoint, required this.communicationAttempt,
    required this.createdAt, required this.updatedAt,
    required this.description, this.advisorName = '',
  });

  factory LeadModel.fromJson(Map<String, dynamic> json) {
    // FIX: Parse out the default zero-time from the database
    String parsedReminder = json['reminder']?.toString() ?? '';
    if (parsedReminder == '0000-00-00 00:00:00') parsedReminder = '';

    return LeadModel(
      id: json['id']?.toString() ?? '',
      clientName: json['client_name']?.toString() ?? 'Unknown Client',
      clientNumber: json['client_number']?.toString() ?? 'N/A',
      advisorCode: json['advisor_code']?.toString() ?? '',
      advisorName: json['advisor_name']?.toString() ?? '',
      source: json['source']?.toString() ?? 'Generated',

      clientAge: json['client_age']?.toString() ?? 'N/A',
      clientOccupation: json['client_occupation']?.toString() ?? 'N/A',

      // Separate Category and Potential
      leadCategory: json['lead_category']?.toString() ?? 'A',
      leadPotential: json['lead_potential']?.toString() ?? 'Warm',

      clientAddress: json['client_address']?.toString() ?? 'N/A',
      ownsHouse: json['owns_house']?.toString() ?? 'N/A',
      annualIncome: json['annual_income']?.toString() ?? 'N/A',

      // FIX: Decision maker is now boolean (1 = Yes, 0 = No)
      keyDecisionMaker: json['key_decision_maker'] == 1 || json['key_decision_maker'] == '1' || json['key_decision_maker'] == true,

      isPriority: json['is_priority'] == 1 || json['is_priority'] == true,
      siteVisitPhoto: (() {
        String rawPhoto = json['site_visit_photo']?.toString() ?? '';
        if (rawPhoto.isEmpty) return '';
        if (rawPhoto.startsWith('http')) return rawPhoto;
        return "https://workiees.com/${rawPhoto.startsWith('/') ? rawPhoto.substring(1) : rawPhoto}";
      })(),
      siteVisitLatitude: double.tryParse(
        (json['site_visit_latitude'] ?? json['latitude'] ?? '').toString(),
      ),
      siteVisitLongitude: double.tryParse(
        (json['site_visit_longitude'] ?? json['longitude'] ?? '').toString(),
      ),
      siteVisitDatetime: json['site_visit_datetime']?.toString() ?? '',

      stage: (json['stage'] == null || json['stage'].toString().isEmpty) ? 'suspecting' : json['stage'].toString(),

      propertyId: json['property_id'] != null ? int.tryParse(json['property_id'].toString()) ?? 0 : 0,
      unitId: json['unit_id'] != null ? int.tryParse(json['unit_id'].toString()) ?? 0 : 0,
      callOutCome: json['call_outcome']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
      reminder: parsedReminder, // Uses the cleaned string
      meetingPoint: json['meeting_point']?.toString() ?? '',

      communicationAttempt: json['communication_attempt'] != null ? int.tryParse(json['communication_attempt'].toString()) ?? 0 : 0,
      createdAt: json['created_at']?.toString().split(' ')[0] ?? '',
      updatedAt: json['updated_at']?.toString().split(' ')[0] ?? '',
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'client_name': clientName,
      'client_number': clientNumber,
      'advisor_code': advisorCode,
      'source': source,
      'client_age': clientAge,
      'client_occupation': clientOccupation,
      'lead_category': leadCategory,
      'lead_potential': leadPotential,
      'client_address': clientAddress,
      'owns_house': ownsHouse,
      'annual_income': annualIncome,
      'key_decision_maker': keyDecisionMaker,
      'is_priority': isPriority,
      'site_visit_photo': siteVisitPhoto,
      'site_visit_latitude': siteVisitLatitude,
      'site_visit_longitude': siteVisitLongitude,
      'site_visit_datetime': siteVisitDatetime,
      'stage': stage,
      'property_id': propertyId,
      'unit_id': unitId,
      'call_outcome': callOutCome,
      'reason': reason,
      'notes': notes,
      'reminder': reminder,
      'meeting_point': meetingPoint,
      'communication_attempt': communicationAttempt,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'description': description,
    };
  }
}

class AdvisorAssignModel {
  final String advisorCode;
  final String name;
  final String profile;
  final int activeLeads;

  AdvisorAssignModel({
    required this.name,
    required this.activeLeads, required this.advisorCode, required this.profile,
  });

  factory AdvisorAssignModel.fromJson(Map<String, dynamic> json) => AdvisorAssignModel(
    name: json['name'] ?? '',
    activeLeads: json['active_leads'] ?? 0,
    advisorCode: json['advisor_code'] ?? '', profile: json['profile'] ?? '',
  );
}
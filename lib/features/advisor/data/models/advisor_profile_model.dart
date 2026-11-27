import 'dart:convert';

class AdvisorProfileModel {
  final String id;
  final String advisorCode;
  final String fullName;
  final String email;
  final String phone;
  final String designation;
  final String status;
  final String profilePhoto;
  final String addressCardFrontPhoto;
  final String addressCardBackPhoto;
  final String panCardPhoto;
  final String panCardBackPhoto;
  final String dob;
  final String gender;
  final String fatherName;
  final String address;
  final String city;
  final String state;
  final String pincode;
  final String aadhaar;
  final String pan;
  final String occupation;
  final String bankName;
  final String accNumber;
  final String ifsc;
  final String nomineeName;
  final String nomineePhone;
  final String relationship;
  final String joinedDate;
  final String leaderId;
  final String advisorType;
  final String slab;
  final String applicationNumber;
  final String maritalStatus;
  final String branchCode;
  final String branchLocation;
  final String headOffice;
  final String primaryProfession;
  final String qualification;
  final String nationality;
  final List<Map<String, String>> referencePersons;

  AdvisorProfileModel({
    required this.id,
    required this.advisorCode,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.designation,
    required this.status,
    required this.profilePhoto,
    required this.addressCardFrontPhoto,
    required this.addressCardBackPhoto,
    required this.panCardPhoto,
    required this.panCardBackPhoto,
    required this.dob,
    required this.gender,
    required this.fatherName,
    required this.address,
    required this.city,
    required this.state,
    required this.pincode,
    required this.aadhaar,
    required this.pan,
    required this.occupation,
    required this.bankName,
    required this.accNumber,
    required this.ifsc,
    required this.nomineeName,
    required this.nomineePhone,
    required this.relationship,
    required this.joinedDate,
    required this.advisorType,
    required this.slab,
    required this.leaderId,
    required this.applicationNumber,
    required this.maritalStatus,
    required this.branchCode,
    required this.branchLocation,
    required this.headOffice,
    required this.primaryProfession,
    required this.qualification,
    required this.nationality,
    required this.referencePersons,
  });

  factory AdvisorProfileModel.fromJson(Map<String, dynamic> json) {
    // Handle responses wrapped in "data" and/or nested inside "advisor_details" (/advisor/profile/{id})
    final outerData = json.containsKey('data') && json['data'] is Map
        ? Map<String, dynamic>.from(json['data'])
        : json;
    final data = outerData.containsKey('advisor_details') && outerData['advisor_details'] is Map
        ? Map<String, dynamic>.from(outerData['advisor_details'])
        : outerData;
    final docs = outerData.containsKey('documents') && outerData['documents'] is Map
        ? Map<String, dynamic>.from(outerData['documents'])
        : <String, dynamic>{};

    const String baseUrl = "https://workiees.com/";
    String resolveUrl(dynamic val, [dynamic fallbackVal]) {
      final raw = (val != null && val.toString().trim().isNotEmpty && val.toString() != 'null')
          ? val.toString().trim()
          : ((fallbackVal != null && fallbackVal.toString().trim().isNotEmpty && fallbackVal.toString() != 'null')
              ? fallbackVal.toString().trim()
              : '');
      if (raw.isEmpty) return '';
      if (raw.startsWith('http')) return raw;
      return baseUrl + (raw.startsWith('/') ? raw.substring(1) : raw);
    }

    String pick(List<dynamic> candidates, [String fallback = 'N/A']) {
      for (final c in candidates) {
        if (c != null) {
          final s = c.toString().trim();
          if (s.isNotEmpty && s != 'null') return s;
        }
      }
      return fallback;
    }

    List<Map<String, String>> refPersons = [];
    if (data['reference_person'] != null) {
      if (data['reference_person'] is List) {
        for (var item in (data['reference_person'] as List)) {
          if (item is Map) {
            refPersons.add({
              'name': item['name']?.toString() ?? 'N/A',
              'address': item['address']?.toString() ?? 'N/A',
              'relationship': item['relationship']?.toString() ?? 'N/A',
              'contact_number': item['contact_number']?.toString() ?? 'N/A',
            });
          }
        }
      } else if (data['reference_person'] is String) {
        try {
          var decoded = jsonDecode(data['reference_person']);
          if (decoded is List) {
            for (var item in decoded) {
              if (item is Map) {
                refPersons.add({
                  'name': item['name']?.toString() ?? 'N/A',
                  'address': item['address']?.toString() ?? 'N/A',
                  'relationship': item['relationship']?.toString() ?? 'N/A',
                  'contact_number': item['contact_number']?.toString() ?? 'N/A',
                });
              }
            }
          } else if (decoded is Map) {
            refPersons.add({
              'name': decoded['name']?.toString() ?? 'N/A',
              'address': decoded['address']?.toString() ?? 'N/A',
              'relationship': decoded['relationship']?.toString() ?? 'N/A',
              'contact_number': decoded['contact_number']?.toString() ?? 'N/A',
            });
          }
        } catch (_) {}
      } else if (data['reference_person'] is Map) {
        var decoded = data['reference_person'] as Map;
        refPersons.add({
          'name': decoded['name']?.toString() ?? 'N/A',
          'address': decoded['address']?.toString() ?? 'N/A',
          'relationship': decoded['relationship']?.toString() ?? 'N/A',
          'contact_number': decoded['contact_number']?.toString() ?? 'N/A',
        });
      }
    }

    return AdvisorProfileModel(
      id: pick([data['id']], ''),
      advisorCode: pick([data['Advisor_code'], data['advisor_code']]),
      fullName: pick([data['full_name'], data['name']], 'Unknown'),
      email: pick([data['email']]),
      phone: pick([data['phone']]),
      designation: pick([data['designation']], 'Advisor'),
      status: pick([data['status']], 'Active'),
      profilePhoto: resolveUrl(data['profile_photo'], docs['profile_photo']),
      addressCardFrontPhoto: resolveUrl(data['addresscard_front_photo'], docs['addresscard_front_photo']),
      addressCardBackPhoto: resolveUrl(data['addresscard_back_photo'], docs['addresscard_back_photo']),
      panCardPhoto: resolveUrl(data['pancard_photo'], docs['pancard_photo']),
      panCardBackPhoto: resolveUrl(data['pancard_back_photo'], docs['pancard_back_photo']),
      dob: pick([data['date_of_birth'], data['dob']]),
      gender: pick([data['gender']]),
      fatherName: pick([data['father_name']]),
      address: pick([data['address']]),
      city: pick([data['city']]),
      state: pick([data['state']]),
      pincode: pick([data['pincode']]),
      aadhaar: pick([data['aadhaar_number'], data['aadhaar']]),
      pan: pick([data['pan_number'], data['pan']]),
      occupation: pick([data['occupation']]),
      bankName: pick([data['bank_name']]),
      accNumber: pick([data['account_number']]),
      ifsc: pick([data['ifsc_code'], data['ifsc']]),
      nomineeName: pick([data['nomineename'], data['nominee_name']]),
      nomineePhone: pick([data['nomineephone'], data['nominee_phone']]),
      relationship: pick([data['relationship']]),
      joinedDate: data['created_at'] != null
          ? data['created_at'].toString().split(' ')[0]
          : 'N/A',
      advisorType: pick([data['advisor_type']], 'Full-time'),
      slab: pick([data['slab']], '0'),
      leaderId: pick([data['leader_id']], '14'),
      applicationNumber: pick([data['Application_number'], data['application_number']]),
      maritalStatus: pick([data['Marital_status'], data['marital_status']]),
      branchCode: pick([data['Branch_code'], data['branch_code']]),
      branchLocation: pick([data['Branch_location'], data['branch_location']]),
      headOffice: pick([data['Head_office'], data['head_office']]),
      primaryProfession: pick([data['Primary_profession'], data['primary_profession']]),
      qualification: pick([data['Qualification'], data['qualification']]),
      nationality: pick([data['nationality']], 'Indian'),
      referencePersons: refPersons,
    );
  }
}

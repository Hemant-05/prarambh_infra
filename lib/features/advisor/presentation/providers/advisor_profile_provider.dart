import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../data/models/advisor_profile_model.dart';
import '../../data/repositories/advisor_profile_repository.dart';

class AdvisorProfileProvider extends ChangeNotifier {
  final AdvisorProfileRepository repository;

  AdvisorProfileProvider({required this.repository});

  AdvisorProfileModel? _profile;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;

  AdvisorProfileModel? get profile => _profile;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  void clearProfile() {
    _profile = null;
    _isLoading = false;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  Future<void> fetchProfile(String advisorId) async {
    _isLoading = true;
    notifyListeners();
    try {
      _profile = await repository.getAdvisorProfile(advisorId);
    } catch (e) {
      debugPrint('Fetch Advisor Profile Error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchProfileByCode(String code) async {
    _isLoading = true;
    notifyListeners();
    try {
      _profile = await repository.getAdvisorByCode(code);
    } catch (e) {
      debugPrint('Fetch Advisor By Code Error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refreshProfile({String? id, String? advisorCode}) async {
    if (advisorCode != null && advisorCode.isNotEmpty && advisorCode != 'N/A') {
      await fetchProfileByCode(advisorCode);
    } else if (id != null && id.isNotEmpty) {
      await fetchProfile(id);
    }
  }

  Future<AdvisorProfileModel?> fetchAdvisorById(String id) async {
    _isLoading = true;
    notifyListeners();
    AdvisorProfileModel profileModel;
    try {
      profileModel = await repository.getSingleAdvisor(id);
      return profileModel;
    } catch (e) {
      debugPrint("fetch advisor by id error : $e ");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    return null;
  }

  Future<bool> requestProfileUpdateOtp(String email) async {
    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
    try {
      _successMessage = await repository.requestProfileUpdateOtp(email);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('Request Profile OTP Provider Error: $e');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> verifyAndUpdateProfile({
    required String id,
    String? advisorCode,
    required String email,
    required String otp,
    String? fullName,
    String? phone,
    String? fatherName,
    String? dob,
    String? gender,
    String? nomineeName,
    String? nomineePhone,
    String? relationship,
    String? occupation,
    String? aadhaar,
    String? pan,
    String? bankName,
    String? accNumber,
    String? ifsc,
    String? address,
    String? city,
    String? state,
    String? pincode,
    String? applicationNumber,
    String? maritalStatus,
    String? branchCode,
    String? branchLocation,
    String? headOffice,
    String? primaryProfession,
    String? qualification,
    String? nationality,
    String? referencePerson,
    File? aadharFront,
    File? aadharBack,
    File? panPhoto,
    File? panBackPhoto,
    File? profilePhoto,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
    try {
      _successMessage = await repository.verifyAndUpdateProfile(
        email: email,
        otp: otp,
        fullName: fullName,
        phone: phone,
        fatherName: fatherName,
        dob: dob,
        gender: gender,
        nomineeName: nomineeName,
        nomineePhone: nomineePhone,
        relationship: relationship,
        occupation: occupation,
        aadhaar: aadhaar,
        pan: pan,
        bankName: bankName,
        accNumber: accNumber,
        ifsc: ifsc,
        address: address,
        city: city,
        state: state,
        pincode: pincode,
        applicationNumber: applicationNumber,
        maritalStatus: maritalStatus,
        branchCode: branchCode,
        branchLocation: branchLocation,
        headOffice: headOffice,
        primaryProfession: primaryProfession,
        qualification: qualification,
        nationality: nationality,
        referencePerson: referencePerson,
        aadharFront: aadharFront,
        aadharBack: aadharBack,
        panPhoto: panPhoto,
        panBackPhoto: panBackPhoto,
        profilePhoto: profilePhoto,
      );
      await refreshProfile(id: id, advisorCode: advisorCode ?? _profile?.advisorCode);
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      debugPrint('Verify & Update Profile Provider Error: $e');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String id,
    String? advisorCode,
    String? fullName,
    String? email,
    String? phone,
    String? fatherName,
    String? dob,
    String? gender,
    String? nomineeName,
    String? nomineePhone,
    String? relationship,
    String? occupation,
    String? aadhaar,
    String? pan,
    String? bankName,
    String? accNumber,
    String? ifsc,
    String? address,
    String? city,
    String? state,
    String? pincode,
    String? applicationNumber,
    String? maritalStatus,
    String? branchCode,
    String? branchLocation,
    String? headOffice,
    String? primaryProfession,
    String? qualification,
    String? nationality,
    String? referencePerson,
    File? aadharFront,
    File? aadharBack,
    File? panPhoto,
    File? panBackPhoto,
    File? profilePhoto,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final success = await repository.updateProfile(
        id: id,
        fullName: fullName,
        email: email,
        phone: phone,
        fatherName: fatherName,
        dob: dob,
        gender: gender,
        nomineeName: nomineeName,
        nomineePhone: nomineePhone,
        relationship: relationship,
        occupation: occupation,
        aadhaar: aadhaar,
        pan: pan,
        bankName: bankName,
        accNumber: accNumber,
        ifsc: ifsc,
        address: address,
        city: city,
        state: state,
        pincode: pincode,
        applicationNumber: applicationNumber,
        maritalStatus: maritalStatus,
        branchCode: branchCode,
        branchLocation: branchLocation,
        headOffice: headOffice,
        primaryProfession: primaryProfession,
        qualification: qualification,
        nationality: nationality,
        referencePerson: referencePerson,
        aadharFront: aadharFront,
        aadharBack: aadharBack,
        panPhoto: panPhoto,
        panBackPhoto: panBackPhoto,
        profilePhoto: profilePhoto,
      );
      if (success) {
        await refreshProfile(id: id, advisorCode: advisorCode ?? _profile?.advisorCode);
      }
      return success;
    } catch (e) {
      debugPrint('Update Profile Provider Error: $e');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}
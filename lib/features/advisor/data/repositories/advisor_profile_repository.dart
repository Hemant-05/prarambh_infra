import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../data/datasources/remote/api_client.dart';
import '../models/advisor_profile_model.dart';

class AdvisorProfileRepository {
  final ApiClient apiClient;

  AdvisorProfileRepository({required this.apiClient});

  String _extractErrorMessage(Object e, String fallback) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (e.message != null && e.message!.isNotEmpty) {
        return e.message!;
      }
    }
    final msg = e.toString();
    if (msg.startsWith('Exception: ')) {
      return msg.substring('Exception: '.length);
    }
    return fallback;
  }

  Future<AdvisorProfileModel> getAdvisorProfile(String advisorId) async {
    try {
      final response = await apiClient.getAdvisorProfile(advisorId);
      if (response['status'] == true || response['status'] == 'success') {
        return AdvisorProfileModel.fromJson(response['data']);
      }
      throw Exception(response['message'] ?? 'Failed to load profile details');
    } catch (e) {
      rethrow;
    }
  }

  Future<AdvisorProfileModel> getAdvisorByCode(String code) async {
    try {
      final response = await apiClient.getAdvisorByCode(code);
      if (response['status'] == true || response['status'] == 'success') {
        return AdvisorProfileModel.fromJson(response['data']);
      }
      throw Exception(response['message'] ?? 'Failed to load advisor by code');
    } catch (e) {
      rethrow;
    }
  }

  Future<AdvisorProfileModel> getSingleAdvisor(String id) async {
    try {
      final response = await apiClient.getSingleAdvisor(id);
      if (response['status']) {
        return AdvisorProfileModel.fromJson(response['data']);
      }
      throw Exception(response['message'] ?? 'Failed to load advisor');
    } catch (e) {
      rethrow;
    }
  }

  Future<String> requestProfileUpdateOtp(String email) async {
    try {
      final response = await apiClient.requestProfileUpdateOtp({'email': email});
      if (response is Map && (response['status'] == true || response['status'] == 'success')) {
        return response['message']?.toString() ??
            'OTP has been sent to your registered email for profile update.';
      }
      throw Exception(
        (response is Map ? response['message']?.toString() : null) ??
            'Failed to send OTP',
      );
    } catch (e) {
      debugPrint('Request Profile OTP Repository Error: $e');
      throw Exception(_extractErrorMessage(e, 'Failed to send OTP. Please try again.'));
    }
  }

  Future<String> verifyAndUpdateProfile({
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
    try {
      final response = await apiClient.verifyAndUpdateAdvisorProfile(
        email,
        otp,
        fullName,
        phone,
        fatherName,
        dob,
        gender,
        nomineeName,
        nomineePhone,
        relationship,
        occupation,
        aadhaar,
        pan,
        bankName,
        accNumber,
        ifsc,
        address,
        city,
        state,
        pincode,
        applicationNumber,
        maritalStatus,
        branchCode,
        branchLocation,
        headOffice,
        primaryProfession,
        qualification,
        nationality,
        referencePerson,
        aadharFront,
        aadharBack,
        panPhoto,
        panBackPhoto,
        profilePhoto,
      );
      if (response is Map && (response['status'] == true || response['status'] == 'success')) {
        return response['message']?.toString() ??
            'OTP verified and profile updated successfully.';
      }
      throw Exception(
        (response is Map ? response['message']?.toString() : null) ??
            'Failed to verify OTP and update profile',
      );
    } catch (e) {
      debugPrint('Verify & Update Profile Repository Error: $e');
      throw Exception(_extractErrorMessage(e, 'OTP verification failed. Please try again.'));
    }
  }

  Future<bool> updateProfile({
    required String id,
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
    try {
      final response = await apiClient.updateAdvisorProfile(
        id, fullName, email, phone, fatherName, dob, gender,
        nomineeName, nomineePhone, relationship, occupation,
        aadhaar, pan, bankName, accNumber, ifsc,
        address, city, state, pincode,
        null, null, // leaderCode, advisorType remain non-editable
        applicationNumber, maritalStatus, branchCode, branchLocation,
        headOffice, primaryProfession, qualification, nationality, referencePerson,
        aadharFront, aadharBack, panPhoto, panBackPhoto, profilePhoto,
      );
      return response['status'] == true || response['status'] == 'success';
    } catch (e) {
      debugPrint('Update Profile Repository Error: $e');
      return false;
    }
  }
}
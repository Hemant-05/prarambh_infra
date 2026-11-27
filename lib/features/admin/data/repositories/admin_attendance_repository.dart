import 'dart:io';
import '../../../../data/datasources/remote/api_client.dart';
import '../models/attendance_model.dart';

class AdminAttendanceRepository {
  final ApiClient apiClient;
  AdminAttendanceRepository({required this.apiClient});

  Future<String?> addMeeting(Map<String, dynamic> data, {File? image}) async {
    try {
      final response = await apiClient.addMeeting(
        data['title'] ?? '',
        data['meeting_date'] ?? '',
        data['start_time'] ?? '',
        data['end_time'] ?? '',
        data['location'] ?? '',
        image,
      );
      if (response['status'] == true) {
        return response['data']?['id']?.toString();
      }
      return null;
    } catch (e) { rethrow; }
  }

  Future<dynamic> getAllMeetings() async {
    try {
      final response = await apiClient.getAllMeetings();
      if (response['status']) {
        return response['data'];
      }
      throw Exception(response['message']);
    } catch (e) { rethrow; }
  }

  Future<dynamic> getSingleMeeting(String meetingId) async {
    try {
      final response = await apiClient.getSingleMeeting(meetingId);
      if (response['status']) {
        return response['data'];
      }
      throw Exception(response['message']);
    } catch (e) { rethrow; }
  }

  Future<bool> updateMeeting(String id, Map<String, dynamic> data, {File? image}) async {
    try {
      final response = await apiClient.updateMeeting(id, data);
      return response != null &&
          (response['status'] == true ||
              response['status'] == 'true' ||
              response['status'] == 'success');
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> deleteMeeting(String id) async {
    try {
      final response = await apiClient.deleteMeeting(id);
      return response['status'];
    } catch (e) { rethrow; }
  }

  Future<dynamic> getDailyAttendance(String date) async {
    try {
      final response = await apiClient.getDailyAttendance(date);
      if (response['status'] == true || response['status'] == 'success') {
        return response['data'];
      }
      throw Exception(response['message'] ?? 'Failed to load daily attendance');
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> checkInAttendance({
    required String meetingId, required String advisorId, required File photo,
  }) async {
    try {
      final response = await apiClient.checkInAttendance(meetingId, advisorId, photo);
      return response['status'];
    } catch (e) { rethrow; }
  }

  Future<bool> checkOutAttendance({
    required String meetingId, required String advisorId, required File photo,
  }) async {
    try {
      final response = await apiClient.checkOutAttendance(meetingId, advisorId, photo);
      return response['status'];
    } catch (e) { rethrow; }
  }

  Future<List<AttendanceModel>> getAttendanceReport() async {
    return [];
  }

  Future<List<dynamic>> exportMeetingsData() async {
    try {
      final response = await apiClient.exportMeetingsData();
      if (response is Map &&
          (response['status'] == true || response['status'] == 'success')) {
        return (response['data'] as List<dynamic>?) ?? [];
      }
      throw Exception(
        (response is Map ? response['message']?.toString() : null) ??
            'Failed to export meetings data',
      );
    } catch (e) {
      rethrow;
    }
  }
}
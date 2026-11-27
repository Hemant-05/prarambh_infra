import 'dart:io';
import 'package:intl/intl.dart';
import '../../../../data/datasources/remote/api_client.dart';
import '../models/advisor_meeting_model.dart';
import '../models/advisor_attendance_history_model.dart';

class AdvisorAttendanceRepository {
  final ApiClient apiClient;

  AdvisorAttendanceRepository({required this.apiClient});

  Future<List<AdvisorMeetingModel>> getAllMeetings() async {
    try {
      final response = await apiClient.getAllMeetings();
      if (response['status'] == true || response['status'] == 'success') {
        final List data = response['data'] ?? [];
        return data.map((e) => AdvisorMeetingModel.fromJson(e)).toList();
      }
      throw Exception(response['message'] ?? 'Failed to load meetings');
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> getSingleMeeting(String id) async {
    try {
      final response = await apiClient.getSingleMeeting(id);
      if (response['status'] == true || response['status'] == 'success') {
        return response['data']; // Returns the meeting object with Attendance[]
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> checkIn(String meetingId, String advisorId, File photo) async {
    try {
      // Send local device time so the backend stores IST instead of defaulting to UTC
      final String nowStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
      final response = await apiClient.checkInAttendance(
        meetingId,
        advisorId,
        photo,
        checkInTime: nowStr,
      );
      return response['status'] == true || response['status'] == 'success';
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> checkOut(String meetingId, String advisorId, File photo) async {
    try {
      // Send local device time so the backend stores IST instead of defaulting to UTC
      final String nowStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
      final response = await apiClient.checkOutAttendance(
        meetingId,
        advisorId,
        photo,
        checkOutTime: nowStr,
      );
      return response['status'] == true || response['status'] == 'success';
    } catch (e) {
      rethrow;
    }
  }

  Future<List<AdvisorMeetingModel>> getDailyMeetings(String date, String advisorId) async {
    try {
      final response = await apiClient.getDailyMeetings(date, advisorId);
      if (response['status'] == true || response['status'] == 'success') {
        final List data = response['data'] ?? [];
        return data.map((e) => AdvisorMeetingModel.fromJson(e)).toList();
      }
      throw Exception(response['message'] ?? 'No meetings found');
    } catch (e) {
      rethrow;
    }
  }

  Future<dynamic> getDailyAttendance(String date) async {
    try {
      final response = await apiClient.getDailyAttendance(date);
      if (response['status'] == true || response['status'] == 'success') {
        return response['data'];
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<AdvisorAttendanceHistoryModel?> getAttendanceHistory(String advisorId) async {
    try {
      final response = await apiClient.getAdvisorAttendance(advisorId);
      if (response['status'] == true || response['status'] == 'success') {
        return AdvisorAttendanceHistoryModel.fromJson(response['data']);
      }
      return null;
    } catch (e) {
      rethrow;
    }
  }
}
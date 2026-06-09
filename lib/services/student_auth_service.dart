import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_dashboard_data.dart';
import 'entrig_push_service.dart';
import 'supabase_service.dart';

/// Roll-number login with session persisted in [SharedPreferences].
class StudentAuthService {
  StudentAuthService._();

  static const String _keyStudentId = 'student_id';
  static const String _keyStudentName = 'student_name';
  static const String _keyRollNumber = 'roll_number';
  static const String _keyClassId = 'class_id';
  static const String _keyClassName = 'class_name';
  static const String _legacyRollKey = 'student_roll_number';

  static SupabaseClient get _client => SupabaseService.client;

  static Future<bool> hasSavedSession() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateLegacyRollKey(prefs);
    final id = prefs.getString(_keyStudentId);
    final roll = prefs.getString(_keyRollNumber);
    return id != null &&
        id.isNotEmpty &&
        roll != null &&
        roll.isNotEmpty;
  }

  static Future<String?> getSavedRollNumber() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateLegacyRollKey(prefs);
    return prefs.getString(_keyRollNumber);
  }

  static Future<void> saveSession(StudentInfo student) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyStudentId, student.id);
    await prefs.setString(_keyStudentName, student.name);
    await prefs.setString(_keyRollNumber, student.rollNumber);
    await prefs.setString(_keyClassId, student.classId);
    await prefs.setString(_keyClassName, student.className);
  }

  static Future<void> clearSession() async {
    await EntrigPushService.unregister();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyStudentId);
    await prefs.remove(_keyStudentName);
    await prefs.remove(_keyRollNumber);
    await prefs.remove(_keyClassId);
    await prefs.remove(_keyClassName);
    await prefs.remove(_legacyRollKey);
  }

  static Future<StudentDashboardData?> fetchDashboardByRoll(
    String rollNumber,
  ) async {
    final data = await _client.rpc(
      'get_student_dashboard',
      params: {'p_roll_number': rollNumber.trim()},
    );

    if (data == null) return null;

    return StudentDashboardData.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  static Future<StudentDashboardData> loginWithRollNumber(
    String rollNumber,
  ) async {
    final dashboard = await fetchDashboardByRoll(rollNumber);
    if (dashboard == null) {
      throw const StudentAuthException(
        'Roll number not found. Contact your class advisor.',
      );
    }
    await saveSession(dashboard.student);
    await EntrigPushService.registerStudent(dashboard.student.id);
    return dashboard;
  }

  /// Restores student dashboard when [hasSavedSession] is true.
  static Future<StudentDashboardData?> restoreSession() async {
    if (!await hasSavedSession()) return null;

    final roll = await getSavedRollNumber();
    if (roll == null || roll.isEmpty) {
      await clearSession();
      return null;
    }

    final dashboard = await fetchDashboardByRoll(roll);
    if (dashboard == null) {
      await clearSession();
      return null;
    }

    await saveSession(dashboard.student);
    await EntrigPushService.registerStudent(dashboard.student.id);
    return dashboard;
  }

  static Future<void> _migrateLegacyRollKey(SharedPreferences prefs) async {
    if (prefs.containsKey(_keyRollNumber)) return;
    final legacy = prefs.getString(_legacyRollKey);
    if (legacy == null || legacy.isEmpty) return;
    await prefs.setString(_keyRollNumber, legacy);
    await prefs.remove(_legacyRollKey);
  }
}

class StudentAuthException implements Exception {
  const StudentAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

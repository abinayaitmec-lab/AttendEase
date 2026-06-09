import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_attendance_summary.dart';
import 'supabase_service.dart';

class AttendanceSummaryService {
  AttendanceSummaryService._();

  static SupabaseClient get _client => SupabaseService.client;
  static final Map<String, int> _totalHeldCacheByClass = {};

  static Future<StudentAttendanceSummary> getStudentAttendanceSummary(
    String studentId,
    String classId,
  ) async {
    final totalHeld = await _getTotalHeldForClass(classId);

    final absentRows = await _client
        .from('attendance')
        .select('date')
        .eq('student_id', studentId);
    final absent = (absentRows as List).length;

    final present = (totalHeld - absent).clamp(0, totalHeld);
    final percentage = totalHeld == 0 ? 0.0 : (present / totalHeld) * 100;

    return StudentAttendanceSummary(
      totalHeld: totalHeld,
      present: present,
      absent: absent,
      percentage: percentage,
    );
  }

  static Future<int> _getTotalHeldForClass(String classId) async {
    final cached = _totalHeldCacheByClass[classId];
    if (cached != null) return cached;

    final classDatesData = await _client
        .from('attendance')
        .select('date')
        .eq('class_id', classId);

    final distinctDates = <String>{};
    for (final row in classDatesData as List) {
      final date = (row as Map<String, dynamic>)['date'] as String;
      distinctDates.add(date);
    }

    final totalHeld = distinctDates.length;
    _totalHeldCacheByClass[classId] = totalHeld;
    return totalHeld;
  }
}

import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_service.dart';

class AttendanceAlertService {
  AttendanceAlertService._();

  static SupabaseClient get _client => SupabaseService.client;

  /// For each student marked absent today: if their attendance % is below 75,
  /// insert an alert so Entrig can notify them.
  static Future<void> evaluateAndAlert({
    required String classId,
    required List<String> absentStudentIds,
  }) async {
    if (absentStudentIds.isEmpty) return;

    final totalHeld = await _countClassDates(classId);
    if (totalHeld == 0) return;

    final absentCounts = await _fetchAbsentCountsForStudents(
      classId,
      absentStudentIds,
    );

    for (final studentId in absentStudentIds) {
      final absent = absentCounts[studentId] ?? 0;
      final present = totalHeld - absent;
      final percentage = (present / totalHeld) * 100;
      final rounded = (percentage * 10).roundToDouble() / 10;

      if (rounded < 75) {
        await _insertAlert(studentId, rounded);
      }
    }
  }

  static Future<int> _countClassDates(String classId) async {
    final data = await _client
        .from('attendance')
        .select('date')
        .eq('class_id', classId);

    final distinct = <String>{};
    for (final row in data as List) {
      distinct.add((row as Map<String, dynamic>)['date'] as String);
    }
    return distinct.length;
  }

  static Future<Map<String, int>> _fetchAbsentCountsForStudents(
    String classId,
    List<String> studentIds,
  ) async {
    final data = await _client
        .from('attendance')
        .select('student_id')
        .eq('class_id', classId)
        .inFilter('student_id', studentIds);

    final counts = <String, int>{};
    for (final row in data as List) {
      final sid = (row as Map<String, dynamic>)['student_id'] as String;
      counts[sid] = (counts[sid] ?? 0) + 1;
    }
    return counts;
  }

  static Future<void> _insertAlert(
    String studentId,
    double percentage,
  ) async {
    await _client.from('attendance_alerts').insert({
      'student_id': studentId,
      'percentage': percentage.toStringAsFixed(1),
    });
  }
}

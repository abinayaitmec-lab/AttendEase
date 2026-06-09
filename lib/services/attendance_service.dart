import 'package:supabase_flutter/supabase_flutter.dart';

import '../utils/date_utils.dart';
import 'supabase_service.dart';

class AttendanceServiceException implements Exception {
  AttendanceServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AttendanceSubmitResult {
  const AttendanceSubmitResult({
    required this.presentCount,
    required this.absentCount,
    required this.total,
    required this.date,
  });

  final int presentCount;
  final int absentCount;
  final int total;
  final DateTime date;
}

class AttendanceService {
  AttendanceService._();

  static SupabaseClient get _client => SupabaseService.client;

  static Future<bool> hasAttendanceForDate({
    required String classId,
    required DateTime date,
  }) async {
    final dateStr = formatDateForDb(date);
    final data = await _client
        .from('attendance')
        .select('id')
        .eq('class_id', classId)
        .eq('date', dateStr)
        .limit(1);

    return (data as List).isNotEmpty;
  }

  /// Student IDs marked absent on this date (rows in attendance table).
  static Future<Set<String>> fetchAbsentStudentIds({
    required String classId,
    required DateTime date,
  }) async {
    final dateStr = formatDateForDb(date);
    final data = await _client
        .from('attendance')
        .select('student_id')
        .eq('class_id', classId)
        .eq('date', dateStr);

    return (data as List)
        .map((row) => (row as Map<String, dynamic>)['student_id'] as String)
        .toSet();
  }

  static Future<List<DateTime>> fetchDistinctClassDates({
    required String classId,
    DateTime? fromDate,
    DateTime? toDate,
  }) async {
    var query = _client
        .from('attendance')
        .select('date')
        .eq('class_id', classId);

    if (fromDate != null) {
      query = query.gte('date', formatDateForDb(fromDate));
    }
    if (toDate != null) {
      query = query.lte('date', formatDateForDb(toDate));
    }

    final data = await query.order('date', ascending: false);
    final unique = <String>{};
    final dates = <DateTime>[];

    for (final row in data as List) {
      final dateStr = (row as Map<String, dynamic>)['date'] as String;
      if (unique.add(dateStr)) {
        dates.add(DateTime.parse(dateStr));
      }
    }

    return dates;
  }

  static Future<void> markStudentAbsent({
    required String studentId,
    required String classId,
    required DateTime date,
    required String staffId,
  }) async {
    try {
      await _client.from('attendance').insert({
        'student_id': studentId,
        'class_id': classId,
        'date': formatDateForDb(date),
        'marked_by': staffId,
      });
    } on PostgrestException catch (e) {
      if (e.code != '23505') rethrow;
    }
  }

  static Future<void> unmarkStudentAbsent({
    required String studentId,
    required DateTime date,
  }) async {
    await _client
        .from('attendance')
        .delete()
        .eq('student_id', studentId)
        .eq('date', formatDateForDb(date));
  }

  static Future<void> markAllPresent({
    required String classId,
    required DateTime date,
  }) async {
    await _client
        .from('attendance')
        .delete()
        .eq('class_id', classId)
        .eq('date', formatDateForDb(date));
  }

  static Future<void> markAllAbsent({
    required String classId,
    required DateTime date,
    required List<String> studentIds,
    required String staffId,
  }) async {
    await markAllPresent(classId: classId, date: date);

    if (studentIds.isEmpty) return;

    final dateStr = formatDateForDb(date);
    final rows = studentIds
        .map(
          (id) => {
            'student_id': id,
            'class_id': classId,
            'date': dateStr,
            'marked_by': staffId,
          },
        )
        .toList();

    await _client.from('attendance').insert(rows);
  }

  static AttendanceSubmitResult buildSummary({
    required int totalStudents,
    required int absentCount,
    required DateTime date,
  }) {
    return AttendanceSubmitResult(
      presentCount: totalStudents - absentCount,
      absentCount: absentCount,
      total: totalStudents,
      date: dateOnly(date),
    );
  }
}

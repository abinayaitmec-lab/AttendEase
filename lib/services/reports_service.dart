import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_attendance_report.dart';
import '../utils/date_utils.dart';
import 'attendance_summary_service.dart';
import 'student_service.dart';
import 'supabase_service.dart';

class ReportsService {
  ReportsService._();

  static SupabaseClient get _client => SupabaseService.client;

  static Future<ClassAttendanceReport> fetchClassReport({
    required String classId,
    required String className,
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final students = await StudentService.fetchStudentsForClass(classId);
    final from = formatDateForDb(fromDate);
    final to = formatDateForDb(toDate);
    final studentCount = students.length;

    final classDatesData = await _client
        .from('attendance')
        .select('date')
        .eq('class_id', classId)
        .gte('date', from)
        .lte('date', to);

    final heldDates = <String>{};
    for (final row in classDatesData as List) {
      heldDates.add((row as Map<String, dynamic>)['date'] as String);
    }
    final absentData = await _client
        .from('attendance')
        .select('student_id, date')
        .eq('class_id', classId)
        .gte('date', from)
        .lte('date', to);

    final absentByStudent = <String, Set<String>>{};
    final absentCountByDate = <String, int>{};
    for (final row in absentData as List) {
      final json = row as Map<String, dynamic>;
      final studentId = json['student_id'] as String;
      final date = json['date'] as String;
      absentByStudent.putIfAbsent(studentId, () => {}).add(date);
      absentCountByDate.update(date, (value) => value + 1, ifAbsent: () => 1);
    }

    final sortedHeldDates = heldDates.toList()
      ..sort((a, b) => b.compareTo(a));

    final reports = await Future.wait(students.map((student) async {
      final studentAbsentDates = absentByStudent[student.id] ?? {};
      final summary = await AttendanceSummaryService.getStudentAttendanceSummary(
        student.id,
        classId,
      );

      final history = sortedHeldDates.map((dateStr) {
        return AttendanceHistoryItem(
          date: DateTime.parse(dateStr),
          isAbsent: studentAbsentDates.contains(dateStr),
        );
      }).toList();

      return StudentAttendanceReport(
        studentId: student.id,
        classId: classId,
        name: student.name,
        rollNumber: student.rollNumber,
        totalHeld: summary.totalHeld,
        absent: summary.absent,
        history: history,
      );
    }));

    final weeklyTrend = _buildWeeklyTrend(
      heldDates: heldDates,
      absentCountByDate: absentCountByDate,
      studentCount: studentCount,
      toDate: dateOnly(toDate),
    );

    return ClassAttendanceReport(
      students: reports,
      fromDate: dateOnly(fromDate),
      toDate: dateOnly(toDate),
      className: className,
      weeklyTrend: weeklyTrend,
    );
  }

  static List<WeeklyAttendanceTrend> _buildWeeklyTrend({
    required Set<String> heldDates,
    required Map<String, int> absentCountByDate,
    required int studentCount,
    required DateTime toDate,
  }) {
    final trends = <WeeklyAttendanceTrend>[];
    final last6WeeksStart = toDate.subtract(const Duration(days: 41));

    for (var i = 0; i < 6; i++) {
      final weekStart = dateOnly(last6WeeksStart.add(Duration(days: i * 7)));
      final weekEnd = dateOnly(weekStart.add(const Duration(days: 6)));

      var totalPresent = 0;
      var totalAbsent = 0;
      var classesHeld = 0;

      for (var d = 0; d < 7; d++) {
        final day = dateOnly(weekStart.add(Duration(days: d)));
        final dayKey = formatDateForDb(day);

        if (!heldDates.contains(dayKey)) {
          continue;
        }

        classesHeld += 1;
        final absent = absentCountByDate[dayKey] ?? 0;
        final present = studentCount > absent ? studentCount - absent : 0;
        totalAbsent += absent;
        totalPresent += present;
      }

      if (classesHeld == 0 || studentCount == 0) {
        continue;
      }

      final denominator = classesHeld * studentCount;
      final averagePercentage = denominator == 0
          ? 0.0
          : (totalPresent / denominator) * 100;

      trends.add(
        WeeklyAttendanceTrend(
          weekStart: weekStart,
          weekEnd: weekEnd,
          averagePercentage: averagePercentage,
          totalPresent: totalPresent,
          totalAbsent: totalAbsent,
          classesHeld: classesHeld,
        ),
      );
    }

    return trends;
  }
}

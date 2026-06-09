import 'dart:math';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student.dart';
import '../utils/date_utils.dart';
import 'student_service.dart';
import 'supabase_service.dart';

class GenerateTestDataResult {
  const GenerateTestDataResult({
    required this.daysGenerated,
    required this.recordsInserted,
  });

  final int daysGenerated;
  final int recordsInserted;
}

typedef TestDataProgressCallback = void Function({
  required int completedBatches,
  required int totalBatches,
  required int recordsInserted,
});

class AttendanceTestDataService {
  AttendanceTestDataService._();

  static const int _batchSize = 200;
  /// 20% chance a student is marked absent (gets a row).
  static const double _absentProbability = 0.2;
  static final Random _random = Random();

  static SupabaseClient get _client => SupabaseService.client;

  static Future<GenerateTestDataResult> generatePast30Days({
    required String classId,
    required String staffId,
    TestDataProgressCallback? onProgress,
  }) async {
    final students = await StudentService.fetchStudentsForClass(classId);
    if (students.isEmpty) {
      throw AttendanceTestDataException(
        'Add students to your class before generating test data.',
      );
    }

    final existingDates = await _fetchExistingDates(classId);
    final datesToFill = _buildEligibleDates(existingDates);

    if (datesToFill.isEmpty) {
      return const GenerateTestDataResult(
        daysGenerated: 0,
        recordsInserted: 0,
      );
    }

    final rows = _buildAbsentOnlyRows(
      students: students,
      classId: classId,
      staffId: staffId,
      dates: datesToFill,
    );

    final totalBatches = rows.isEmpty
        ? 0
        : (rows.length / _batchSize).ceil();
    var inserted = 0;

    for (var i = 0; i < rows.length; i += _batchSize) {
      final end = min(i + _batchSize, rows.length);
      final batch = rows.sublist(i, end);

      await _client.from('attendance').insert(batch);

      inserted += batch.length;
      onProgress?.call(
        completedBatches: (i ~/ _batchSize) + 1,
        totalBatches: totalBatches,
        recordsInserted: inserted,
      );
    }

    return GenerateTestDataResult(
      daysGenerated: datesToFill.length,
      recordsInserted: inserted,
    );
  }

  static Future<Set<String>> _fetchExistingDates(String classId) async {
    final data = await _client
        .from('attendance')
        .select('date')
        .eq('class_id', classId);

    final dates = <String>{};
    for (final row in data as List) {
      dates.add((row as Map<String, dynamic>)['date'] as String);
    }
    return dates;
  }

  static List<DateTime> _buildEligibleDates(Set<String> existingDates) {
    final today = dateOnly(DateTime.now());
    final eligible = <DateTime>[];

    for (var i = 0; i < 30; i++) {
      final day = today.subtract(Duration(days: i));
      if (day.weekday == DateTime.sunday) continue;

      final dateStr = formatDateForDb(day);
      if (existingDates.contains(dateStr)) continue;

      eligible.add(day);
    }

    return eligible;
  }

  /// Only absent students get rows (~20% per student per day).
  static List<Map<String, dynamic>> _buildAbsentOnlyRows({
    required List<Student> students,
    required String classId,
    required String staffId,
    required List<DateTime> dates,
  }) {
    final rows = <Map<String, dynamic>>[];

    for (final date in dates) {
      final dateStr = formatDateForDb(date);
      for (final student in students) {
        if (_random.nextDouble() >= _absentProbability) continue;

        rows.add({
          'student_id': student.id,
          'class_id': classId,
          'date': dateStr,
          'marked_by': staffId,
        });
      }
    }

    return rows;
  }
}

class AttendanceTestDataException implements Exception {
  AttendanceTestDataException(this.message);

  final String message;

  @override
  String toString() => message;
}

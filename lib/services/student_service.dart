import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student.dart';
import '../utils/bulk_student_parser.dart';
import 'supabase_service.dart';

class StudentServiceException implements Exception {
  StudentServiceException(this.message);

  final String message;

  @override
  String toString() => message;
}

class BulkAddStudentsResult {
  const BulkAddStudentsResult({
    required this.addedCount,
    required this.skippedDuplicates,
    required this.formatErrors,
  });

  final int addedCount;
  final List<String> skippedDuplicates;
  final List<String> formatErrors;

  bool get hasFormatErrors => formatErrors.isNotEmpty;
  bool get hasSkipped => skippedDuplicates.isNotEmpty;
}

class StudentService {
  StudentService._();

  static SupabaseClient get _client => SupabaseService.client;

  static Future<List<Student>> fetchStudentsForClass(String classId) async {
    final data = await _client
        .from('students')
        .select()
        .eq('class_id', classId)
        .order('roll_number', ascending: true);

    return (data as List)
        .map((row) => Student.fromJson(row as Map<String, dynamic>))
        .toList();
  }

  static Future<Set<String>> _existingRollNumbers(String classId) async {
    final data = await _client
        .from('students')
        .select('roll_number')
        .eq('class_id', classId);

    return (data as List)
        .map((row) => (row as Map<String, dynamic>)['roll_number'] as String)
        .toSet();
  }

  static Future<Student> addStudent({
    required String classId,
    required String name,
    required String rollNumber,
  }) async {
    final roll = rollNumber.trim();
    final studentName = name.trim();

    if (roll.isEmpty || studentName.isEmpty) {
      throw StudentServiceException('Roll number and name are required.');
    }

    try {
      final row = await _client
          .from('students')
          .insert({
            'class_id': classId,
            'name': studentName,
            'roll_number': roll,
          })
          .select()
          .single();

      return Student.fromJson(row);
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        throw StudentServiceException(
          'Roll number "$roll" already exists in your class.',
        );
      }
      rethrow;
    }
  }

  static Future<void> deleteStudent(String studentId) async {
    await _client.from('students').delete().eq('id', studentId);
  }

  static Future<BulkAddStudentsResult> bulkAddStudents({
    required String classId,
    required String pastedText,
  }) async {
    final parsed = parseBulkStudentText(pastedText);

    if (parsed.valid.isEmpty && parsed.formatErrors.isNotEmpty) {
      return BulkAddStudentsResult(
        addedCount: 0,
        skippedDuplicates: const [],
        formatErrors: parsed.formatErrors,
      );
    }

    if (parsed.valid.isEmpty) {
      throw StudentServiceException('Paste at least one student line.');
    }

    final existing = await _existingRollNumbers(classId);
    final seenInBatch = <String>{};
    final toInsert = <Map<String, dynamic>>[];
    final skippedDuplicates = <String>[];

    for (final line in parsed.valid) {
      final roll = line.rollNumber;

      if (existing.contains(roll) || seenInBatch.contains(roll)) {
        skippedDuplicates.add(
          'Line ${line.lineNumber}: roll $roll already exists (skipped)',
        );
        continue;
      }

      seenInBatch.add(roll);
      toInsert.add({
        'class_id': classId,
        'roll_number': roll,
        'name': line.name,
      });
    }

    if (toInsert.isNotEmpty) {
      try {
        await _client.from('students').insert(toInsert);
      } on PostgrestException catch (e) {
        if (e.code == '23505') {
          throw StudentServiceException(
            'Some roll numbers already exist. Refresh and try again.',
          );
        }
        rethrow;
      }
    }

    return BulkAddStudentsResult(
      addedCount: toInsert.length,
      skippedDuplicates: skippedDuplicates,
      formatErrors: parsed.formatErrors,
    );
  }
}

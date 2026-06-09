class AttendanceHistoryItem {
  const AttendanceHistoryItem({
    required this.date,
    required this.isAbsent,
  });

  final DateTime date;
  final bool isAbsent;

  bool get isPresent => !isAbsent;
}

class StudentAttendanceReport {
  const StudentAttendanceReport({
    required this.studentId,
    required this.classId,
    required this.name,
    required this.rollNumber,
    required this.totalHeld,
    required this.absent,
    required this.history,
  });

  final String studentId;
  final String classId;
  final String name;
  final String rollNumber;
  final int totalHeld;
  final int absent;
  final List<AttendanceHistoryItem> history;

  int get attended => totalHeld - absent;

  double get percentage {
    if (totalHeld == 0) return 0;
    return (attended / totalHeld) * 100;
  }

  bool get isBelow75 => percentage < 75;
}

class ClassAttendanceReport {
  const ClassAttendanceReport({
    required this.students,
    required this.fromDate,
    required this.toDate,
    required this.className,
    required this.weeklyTrend,
  });

  final List<StudentAttendanceReport> students;
  final DateTime fromDate;
  final DateTime toDate;
  final String className;
  final List<WeeklyAttendanceTrend> weeklyTrend;

  int get totalStudents => students.length;

  double get averagePercentage {
    if (students.isEmpty) return 0;
    return students.map((s) => s.percentage).reduce((a, b) => a + b) /
        students.length;
  }

  int get below75Count => students.where((s) => s.isBelow75).length;

  List<StudentAttendanceReport> get below75Students =>
      students.where((s) => s.isBelow75).toList();
}

class WeeklyAttendanceTrend {
  const WeeklyAttendanceTrend({
    required this.weekStart,
    required this.weekEnd,
    required this.averagePercentage,
    required this.totalPresent,
    required this.totalAbsent,
    required this.classesHeld,
  });

  final DateTime weekStart;
  final DateTime weekEnd;
  final double averagePercentage;
  final int totalPresent;
  final int totalAbsent;
  final int classesHeld;
}

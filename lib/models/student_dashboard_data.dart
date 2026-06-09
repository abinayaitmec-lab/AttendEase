class StudentInfo {
  const StudentInfo({
    required this.id,
    required this.name,
    required this.rollNumber,
    required this.classId,
    required this.className,
  });

  final String id;
  final String name;
  final String rollNumber;
  final String classId;
  final String className;

  factory StudentInfo.fromJson(Map<String, dynamic> json) {
    return StudentInfo(
      id: json['id'] as String,
      name: json['name'] as String,
      rollNumber: json['roll_number'] as String,
      classId: json['class_id'] as String,
      className: json['class_name'] as String,
    );
  }
}

class AttendanceHistoryItem {
  const AttendanceHistoryItem({
    required this.date,
    required this.isAbsent,
  });

  final DateTime date;
  final bool isAbsent;

  bool get isPresent => !isAbsent;
}

class StudentDashboardData {
  const StudentDashboardData({
    required this.student,
    required this.history,
  });

  final StudentInfo student;
  final List<AttendanceHistoryItem> history;

  int get totalHeld => history.length;

  int get totalAttended => history.where((h) => h.isPresent).length;

  int get totalAbsent => history.where((h) => h.isAbsent).length;

  double get attendancePercentage {
    if (totalHeld == 0) return 0;
    return (totalAttended / totalHeld) * 100;
  }

  factory StudentDashboardData.fromJson(Map<String, dynamic> json) {
    final studentJson = json['student'] as Map<String, dynamic>;

    final classDates = (json['class_dates'] as List<dynamic>? ?? [])
        .map((d) => d as String)
        .toSet();

    final absentDates = (json['absent_dates'] as List<dynamic>? ?? [])
        .map((d) => d as String)
        .toSet();

    final sortedDates = classDates.toList()..sort((a, b) => b.compareTo(a));

    final history = sortedDates
        .map(
          (dateStr) => AttendanceHistoryItem(
            date: DateTime.parse(dateStr),
            isAbsent: absentDates.contains(dateStr),
          ),
        )
        .toList();

    return StudentDashboardData(
      student: StudentInfo.fromJson(studentJson),
      history: history,
    );
  }
}

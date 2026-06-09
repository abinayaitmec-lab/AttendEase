class StudentAttendanceSummary {
  const StudentAttendanceSummary({
    required this.totalHeld,
    required this.present,
    required this.absent,
    required this.percentage,
  });

  final int totalHeld;
  final int present;
  final int absent;
  final double percentage;
}

class AttendanceAlert {
  const AttendanceAlert({
    required this.id,
    required this.studentId,
    required this.percentage,
    this.createdAt,
  });

  final String id;
  final String studentId;
  final double percentage;
  final DateTime? createdAt;

  factory AttendanceAlert.fromJson(Map<String, dynamic> json) {
    return AttendanceAlert(
      id: json['id'] as String,
      studentId: json['student_id'] as String,
      percentage: (json['percentage'] as num).toDouble(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }
}

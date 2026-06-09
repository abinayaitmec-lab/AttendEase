import 'package:flutter/material.dart';

import '../../models/student_attendance_report.dart';
import '../../models/student_attendance_summary.dart';
import '../../services/attendance_summary_service.dart';
import '../../utils/attendance_colors.dart';
import '../../utils/bunk_calculator.dart';
import '../../utils/date_utils.dart';

class StudentReportDetailScreen extends StatefulWidget {
  const StudentReportDetailScreen({
    super.key,
    required this.report,
    required this.fromDate,
    required this.toDate,
  });

  final StudentAttendanceReport report;
  final DateTime fromDate;
  final DateTime toDate;

  @override
  State<StudentReportDetailScreen> createState() =>
      _StudentReportDetailScreenState();
}

class _StudentReportDetailScreenState extends State<StudentReportDetailScreen> {
  StudentAttendanceSummary? _summary;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    try {
      final summary = await AttendanceSummaryService.getStudentAttendanceSummary(
        widget.report.studentId,
        widget.report.classId,
      );
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final fromDate = widget.fromDate;
    final toDate = widget.toDate;
    final percentage = _summary?.percentage ?? report.percentage;
    final present = _summary?.present ?? report.attended;
    final absent = _summary?.absent ?? report.absent;
    final totalHeld = _summary?.totalHeld ?? report.totalHeld;
    final color = attendancePercentageColor(percentage);
    final bunk = bunkCalculatorMessage(
      totalHeld: totalHeld,
      attended: present,
      percentage: percentage,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Report'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            const SizedBox(height: 12),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.name,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text('Roll: ${report.rollNumber}'),
                  Text(
                    '${formatDisplayDate(fromDate)} — ${formatDisplayDate(toDate)}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white54,
                        ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      '${percentage.toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                  Center(
                    child: Text(
                      attendanceLevelLabel(percentage),
                      style: TextStyle(color: color),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _MiniStat(label: 'Present', value: '$present'),
                      _MiniStat(label: 'Absent', value: '$absent'),
                      _MiniStat(label: 'Held', value: '$totalHeld'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bunk Calculator',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(bunk.message),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Attendance History',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (report.history.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No attendance in selected period.'),
              ),
            )
          else
            ...report.history.map(
              (item) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: Icon(
                    item.isAbsent ? Icons.cancel : Icons.check_circle,
                    color: item.isAbsent
                        ? Colors.redAccent
                        : Colors.greenAccent,
                  ),
                  title: Text(formatDisplayDate(item.date)),
                  trailing: Text(
                    item.isAbsent ? 'Absent' : 'Present',
                    style: TextStyle(
                      color: item.isAbsent
                          ? Colors.redAccent
                          : Colors.greenAccent,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: Theme.of(context).textTheme.titleLarge),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.white54,
              ),
        ),
      ],
    );
  }
}

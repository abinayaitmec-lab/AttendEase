import 'package:flutter/material.dart';
import 'package:percent_indicator/percent_indicator.dart';

import '../../models/student_dashboard_data.dart';
import '../../services/student_auth_service.dart';
import '../../utils/bunk_calculator.dart';
import '../../utils/date_utils.dart';
import '../home/role_selection_screen.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({
    super.key,
    required this.initialData,
  });

  final StudentDashboardData initialData;

  @override
  State<StudentDashboardScreen> createState() =>
      _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  late StudentDashboardData _data;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _data = widget.initialData;
  }

  Future<void> _refresh() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final roll = await StudentAuthService.getSavedRollNumber();
      if (roll == null) throw Exception('Session expired');

      final refreshed = await StudentAuthService.fetchDashboardByRoll(roll);
      if (!mounted) return;

      if (refreshed == null) {
        await _logout();
        return;
      }

      setState(() {
        _data = refreshed;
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

  Future<void> _logout() async {
    await StudentAuthService.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      (_) => false,
    );
  }


  @override
  Widget build(BuildContext context) {
    final totalHeld = _data.totalHeld;
    final totalAttended = _data.totalAttended;
    final totalAbsent = _data.totalAbsent;
    final percentage = _data.attendancePercentage;
    final bunk = bunkCalculatorMessage(
      totalHeld: totalHeld,
      attended: totalAttended,
      percentage: percentage,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Attendance'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
          ),
        ],
      ),
      body: _loading && _data.history.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_error != null) ...[
                    Text(_error!, style: const TextStyle(color: Colors.redAccent)),
                    const SizedBox(height: 12),
                  ],
                  _buildProfileHeader(context),
                  const SizedBox(height: 16),
                  _buildAttendanceCircle(
                    context,
                    percentage,
                    totalHeld: totalHeld,
                    totalAttended: totalAttended,
                    totalAbsent: totalAbsent,
                  ),
                  const SizedBox(height: 16),
                  _buildBunkCard(context, bunk),
                  const SizedBox(height: 24),
                  Text(
                    'Attendance History',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (_data.history.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No attendance marked yet.',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.white54,
                              ),
                        ),
                      ),
                    )
                  else
                    ..._data.history.map(_buildHistoryRow),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: _logout,
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileHeader(BuildContext context) {
    final s = _data.student;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text('Roll: ${s.rollNumber}'),
            Text('Class: ${s.className}'),
          ],
        ),
      ),
    );
  }


  Widget _buildAttendanceCircle(
    BuildContext context,
    double percentage, {
    required int totalHeld,
    required int totalAttended,
    required int totalAbsent,
  }) {
    final progress = (percentage / 100).clamp(0.0, 1.0);
    Color progressColor;

    if (percentage >= 75) {
      progressColor = const Color(0xFF4CAF50);
    } else if (percentage >= 65) {
      progressColor = const Color(0xFFFF9800);
    } else {
      progressColor = const Color(0xFFF44336);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Attendance Summary',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _StatChip(
                  label: 'Classes held',
                  value: '$totalHeld',
                ),
                _StatChip(
                  label: 'Attended',
                  value: '$totalAttended',
                ),
                _StatChip(
                  label: 'Absent',
                  value: '$totalAbsent',
                ),
              ],
            ),
            const SizedBox(height: 20),
            Center(
              child: CircularPercentIndicator(
                radius: 70,
                lineWidth: 12,
                percent: progress,
                animation: true,
                circularStrokeCap: CircularStrokeCap.round,
                backgroundColor: const Color(0xFF2A2F3A),
                progressColor: progressColor,
                center: Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: progressColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _levelLabel(percentage),
              textAlign: TextAlign.center,
              style: TextStyle(color: progressColor),
            ),
          ],
        ),
      ),
    );
  }

  String _levelLabel(double percentage) {
    final level = attendanceLevelForPercentage(percentage);
    switch (level) {
      case AttendanceLevel.safe:
        return '🟢 Safe (75%+)';
      case AttendanceLevel.warning:
        return '🟡 Warning (65–74%)';
      case AttendanceLevel.danger:
        return '🔴 Danger (below 65%)';
    }
  }

  Widget _buildBunkCard(BuildContext context, BunkCalculatorResult bunk) {
    Color borderColor;
    switch (bunk.level) {
      case AttendanceLevel.safe:
        borderColor = Colors.greenAccent;
      case AttendanceLevel.warning:
        borderColor = Colors.amber;
      case AttendanceLevel.danger:
        borderColor = Colors.redAccent;
    }

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: borderColor.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bunk Calculator',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            Text(
              bunk.message,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryRow(AttendanceHistoryItem item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          item.isPresent ? Icons.check_circle : Icons.cancel,
          color: item.isPresent ? Colors.greenAccent : Colors.redAccent,
        ),
        title: Text(formatDisplayDate(item.date)),
        trailing: Text(
          item.isPresent ? 'Present' : 'Absent',
          style: TextStyle(
            color: item.isPresent ? Colors.greenAccent : Colors.redAccent,
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge,
        ),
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

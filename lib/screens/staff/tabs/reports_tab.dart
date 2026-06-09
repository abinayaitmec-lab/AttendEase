import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../models/staff_profile.dart';
import '../../../models/student_attendance_report.dart';
import '../../../services/reports_service.dart';
import '../../../utils/attendance_colors.dart';
import '../../../utils/date_utils.dart';
import '../../../utils/report_share_formatter.dart';
import '../../../utils/share_text.dart';
import '../../../widgets/student_avatar.dart';
import '../student_report_detail_screen.dart';

enum ReportSortOption {
  percentageLowToHigh,
  rollNumber,
  name,
}

class ReportsTab extends StatefulWidget {
  const ReportsTab({
    super.key,
    required this.profile,
    this.isActive = false,
  });

  final StaffProfile profile;
  final bool isActive;

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  late DateTime _fromDate;
  late DateTime _toDate;
  ReportSortOption _sort = ReportSortOption.percentageLowToHigh;

  ClassAttendanceReport? _report;
  bool _loading = false;
  bool _sharing = false;
  String? _error;
  int _touchedTrendIndex = -1;

  @override
  void initState() {
    super.initState();
    final today = dateOnly(DateTime.now());
    _toDate = today;
    _fromDate = today.subtract(const Duration(days: 30));
    if (widget.isActive) {
      _loadReport();
    }
  }

  @override
  void didUpdateWidget(ReportsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _loadReport();
    }
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final report = await ReportsService.fetchClassReport(
        classId: widget.profile.classId,
        className: widget.profile.className,
        fromDate: _fromDate,
        toDate: _toDate,
      );

      if (!mounted) return;
      setState(() {
        _report = report;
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

  Future<void> _pickFromDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fromDate,
      firstDate: DateTime(2020),
      lastDate: _toDate,
    );
    if (picked != null) setState(() => _fromDate = dateOnly(picked));
  }

  Future<void> _pickToDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _toDate,
      firstDate: _fromDate,
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _toDate = dateOnly(picked));
  }

  List<StudentAttendanceReport> _sortedStudents(
    List<StudentAttendanceReport> students,
  ) {
    final list = List<StudentAttendanceReport>.from(students);
    switch (_sort) {
      case ReportSortOption.percentageLowToHigh:
        list.sort((a, b) => a.percentage.compareTo(b.percentage));
      case ReportSortOption.rollNumber:
        list.sort((a, b) => a.rollNumber.compareTo(b.rollNumber));
      case ReportSortOption.name:
        list.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
    }
    return list;
  }

  Future<void> _shareReport() async {
    final report = _report;
    if (report == null || _sharing) return;

    setState(() => _sharing = true);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(),
            SizedBox(width: 20),
            Expanded(child: Text('Preparing report...')),
          ],
        ),
      ),
    );

    String text;
    try {
      await Future<void>.delayed(Duration.zero);
      text = formatClassReportForShare(report);
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }

    if (!mounted) return;

    try {
      final result = await sharePlainText(text);

      if (!mounted) return;
      if (result.message.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result.message)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not share report: $e')),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  void _openStudentDetail(StudentAttendanceReport student) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudentReportDetailScreen(
          report: student,
          fromDate: _fromDate,
          toDate: _toDate,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
            child: Row(
              children: [
                Text(
                  'Reports',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                IconButton(
                  onPressed:
                      _report == null || _loading || _sharing ? null : _shareReport,
                  icon: _sharing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.share_outlined),
                  tooltip: 'Share summary',
                ),
                IconButton(
                  onPressed: _loading ? null : _loadReport,
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Refresh',
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadReport,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final report = _report!;
    final sorted = _sortedStudents(report.students);
    final danger = _sortedStudents(report.below75Students);

    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSummaryCards(report),
          const SizedBox(height: 16),
          _buildWeeklyTrendCard(report.weeklyTrend),
          const SizedBox(height: 16),
          _buildFilterCard(),
          const SizedBox(height: 16),
          _buildSortChips(),
          if (danger.isNotEmpty) ...[
            const SizedBox(height: 8),
            _buildDangerSection(danger),
          ],
          const SizedBox(height: 16),
          Text(
            'All Students',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (sorted.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('No students in this class.'),
              ),
            )
          else
            ...sorted.map(
              (student) => _StudentReportTile(
                report: student,
                onTap: () => _openStudentDetail(student),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(ClassAttendanceReport report) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label: 'Students',
            value: '${report.totalStudents}',
            icon: Icons.groups_outlined,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryCard(
            label: 'Class avg',
            value: '${report.averagePercentage.toStringAsFixed(1)}%',
            icon: Icons.percent,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryCard(
            label: 'Below 75%',
            value: '${report.below75Count}',
            icon: Icons.warning_amber_outlined,
            accent: Colors.redAccent,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Date range',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _pickFromDate,
                    child: Text(
                      'From\n${formatDateForDb(_fromDate)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward, size: 18),
                ),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _pickToDate,
                    child: Text(
                      'To\n${formatDateForDb(_toDate)}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _loadReport,
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyTrendCard(List<WeeklyAttendanceTrend> trend) {
    if (trend.length < 2) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Not enough data to show trends yet.\nMark attendance for a few weeks first.',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Weekly Attendance Trend',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  maxY: 100,
                  alignment: BarChartAlignment.spaceAround,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 20,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: const Color(0xFF9E9E9E).withValues(alpha: 0.25),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => const Color(0xFF1E1F24),
                      tooltipRoundedRadius: 10,
                      fitInsideVertically: true,
                      fitInsideHorizontally: true,
                      getTooltipItem: (group, _, rod, __) {
                        final item = trend[group.x.toInt()];
                        return BarTooltipItem(
                          '${_weekRangeLabel(item.weekStart, item.weekEnd)}\n'
                          '${item.averagePercentage.toStringAsFixed(1)}%\n'
                          'Present: ${item.totalPresent} · Absent: ${item.totalAbsent}',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                    touchCallback: (event, response) {
                      if (!event.isInterestedForInteractions) {
                        setState(() => _touchedTrendIndex = -1);
                        return;
                      }
                      final index = response?.spot?.touchedBarGroupIndex ?? -1;
                      setState(() => _touchedTrendIndex = index);
                    },
                  ),
                  titlesData: FlTitlesData(
                    topTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= trend.length) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            '${trend[index].averagePercentage.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 20,
                        reservedSize: 34,
                        getTitlesWidget: (value, meta) => Text(
                          '${value.toInt()}%',
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 34,
                        getTitlesWidget: (value, meta) {
                          final index = value.toInt();
                          if (index < 0 || index >= trend.length) {
                            return const SizedBox.shrink();
                          }
                          final item = trend[index];
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              _shortWeekLabel(item.weekStart, item.weekEnd),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 10,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < trend.length; i++)
                      _buildTrendBarGroup(i, trend[i]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  BarChartGroupData _buildTrendBarGroup(int x, WeeklyAttendanceTrend item) {
    final color = _trendColor(item.averagePercentage);
    final isTouched = _touchedTrendIndex == x;

    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: item.averagePercentage.clamp(0.0, 100.0),
          color: color,
          width: isTouched ? 24 : 20,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
          backDrawRodData: BackgroundBarChartRodData(
            show: true,
            toY: 100,
            color: const Color(0xFF2A2F3A),
          ),
        ),
      ],
      showingTooltipIndicators: isTouched ? [0] : [],
    );
  }

  Color _trendColor(double percentage) {
    if (percentage >= 75) return const Color(0xFF4CAF50);
    if (percentage >= 65) return const Color(0xFFFF9800);
    return const Color(0xFFF44336);
  }

  String _shortWeekLabel(DateTime start, DateTime end) {
    final startFmt = DateFormat('MMM d').format(start);
    final endFmt = DateFormat('d').format(end);
    return '$startFmt-$endFmt';
  }

  String _weekRangeLabel(DateTime start, DateTime end) {
    final startFmt = DateFormat('MMM d').format(start);
    final endFmt = DateFormat('MMM d').format(end);
    return '$startFmt - $endFmt';
  }

  Widget _buildSortChips() {
    return Wrap(
      spacing: 8,
      children: [
        ChoiceChip(
          label: const Text('% Low → High'),
          selected: _sort == ReportSortOption.percentageLowToHigh,
          onSelected: (_) {
            setState(() => _sort = ReportSortOption.percentageLowToHigh);
          },
        ),
        ChoiceChip(
          label: const Text('Roll no.'),
          selected: _sort == ReportSortOption.rollNumber,
          onSelected: (_) {
            setState(() => _sort = ReportSortOption.rollNumber);
          },
        ),
        ChoiceChip(
          label: const Text('Name'),
          selected: _sort == ReportSortOption.name,
          onSelected: (_) {
            setState(() => _sort = ReportSortOption.name);
          },
        ),
      ],
    );
  }

  Widget _buildDangerSection(List<StudentAttendanceReport> danger) {
    return Card(
      color: const Color(0xFF2A1518),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.redAccent),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text(
                  '⚠️ Students Needing Attention',
                  style: TextStyle(
                    color: Colors.redAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${danger.length}',
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...danger.map(
              (student) => _StudentReportTile(
                report: student,
                compact: true,
                onTap: () => _openStudentDetail(student),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          children: [
            Icon(icon, size: 20, color: accent ?? Colors.white70),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentReportTile extends StatelessWidget {
  const _StudentReportTile({
    required this.report,
    required this.onTap,
    this.compact = false,
  });

  final StudentAttendanceReport report;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color = attendancePercentageColor(report.percentage);
    final statusText = attendanceLevelLabel(report.percentage)
        .replaceAll('🟢 ', '')
        .replaceAll('🟡 ', '')
        .replaceAll('🔴 ', '');

    return Card(
      margin: EdgeInsets.only(bottom: compact ? 8 : 10),
      elevation: 2,
      color: const Color(0xFF1B1F2A),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: compact ? 10 : 12,
              ),
              child: Row(
                children: [
                  StudentAvatar(name: report.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          report.name,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Roll: ${report.rollNumber}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${report.percentage.toStringAsFixed(1)}%',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: color,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: color,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right, color: Colors.white38),
                ],
              ),
            ),
            if (!compact)
              const Divider(
                height: 1,
                thickness: 1,
                color: Color(0xFF2A2F3A),
                indent: 12,
                endIndent: 12,
              ),
          ],
        ),
      ),
    );
  }
}

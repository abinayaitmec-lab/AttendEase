import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../models/staff_profile.dart';
import '../../../models/student.dart';
import '../../../services/attendance_alert_service.dart';
import '../../../services/attendance_service.dart';
import '../../../services/student_service.dart';
import '../../../utils/date_utils.dart' hide isSameDay;
import '../../../widgets/student_avatar.dart';

class _StudentAttendanceEntry {
  _StudentAttendanceEntry({
    required this.student,
    this.isPresent = true,
  });

  final Student student;
  bool isPresent;
}

class AttendanceTab extends StatefulWidget {
  const AttendanceTab({
    super.key,
    required this.profile,
    this.isActive = false,
  });

  final StaffProfile profile;
  final bool isActive;

  @override
  State<AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<AttendanceTab> {
  DateTime _selectedDate = dateOnly(DateTime.now());
  DateTime _focusedDay = dateOnly(DateTime.now());
  CalendarFormat _calendarFormat = CalendarFormat.week;
  List<_StudentAttendanceEntry> _entries = [];
  Set<DateTime> _markedDates = {};
  bool _loading = false;
  bool _loadingMarkedDates = false;
  bool _busy = false;
  String? _error;
  AttendanceSubmitResult? _summary;
  bool _hasLoadedOnce = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) {
      _loadMarkedDates();
      _loadData();
    }
  }

  @override
  void didUpdateWidget(AttendanceTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _loadMarkedDates();
      _loadData();
    }
  }

  Future<void> _loadMarkedDates() async {
    setState(() => _loadingMarkedDates = true);
    try {
      final dates = await AttendanceService.fetchDistinctClassDates(
        classId: widget.profile.classId,
      );
      if (!mounted) return;
      setState(() {
        _markedDates = dates.map(dateOnly).toSet();
        _loadingMarkedDates = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMarkedDates = false);
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
      _summary = null;
    });

    try {
      final results = await Future.wait([
        StudentService.fetchStudentsForClass(widget.profile.classId),
        AttendanceService.fetchAbsentStudentIds(
          classId: widget.profile.classId,
          date: _selectedDate,
        ),
      ]);

      final students = results[0] as List<Student>;
      final absentIds = results[1] as Set<String>;

      final entries = students
          .map(
            (s) => _StudentAttendanceEntry(
              student: s,
              isPresent: !absentIds.contains(s.id),
            ),
          )
          .toList();

      AttendanceSubmitResult? summary;
      if (absentIds.isNotEmpty && entries.isNotEmpty) {
        summary = AttendanceService.buildSummary(
          totalStudents: entries.length,
          absentCount: absentIds.length,
          date: _selectedDate,
        );
      }

      if (!mounted) return;
      setState(() {
        _entries = entries;
        _summary = summary;
        _loading = false;
        _hasLoadedOnce = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
        _hasLoadedOnce = true;
      });
    }
  }

  Future<void> _toggleStudent(_StudentAttendanceEntry entry, bool absent) async {
    setState(() => _busy = true);

    try {
      if (absent) {
        await AttendanceService.markStudentAbsent(
          studentId: entry.student.id,
          classId: widget.profile.classId,
          date: _selectedDate,
          staffId: widget.profile.id,
        );
      } else {
        await AttendanceService.unmarkStudentAbsent(
          studentId: entry.student.id,
          date: _selectedDate,
        );
      }

      if (!mounted) return;
      setState(() {
        entry.isPresent = !absent;
        _summary = null;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _markAllPresent() async {
    setState(() => _busy = true);
    try {
      await AttendanceService.markAllPresent(
        classId: widget.profile.classId,
        date: _selectedDate,
      );
      if (!mounted) return;
      setState(() {
        for (final entry in _entries) {
          entry.isPresent = true;
        }
        _summary = null;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _markAllAbsent() async {
    setState(() => _busy = true);
    try {
      await AttendanceService.markAllAbsent(
        classId: widget.profile.classId,
        date: _selectedDate,
        studentIds: _entries.map((e) => e.student.id).toList(),
        staffId: widget.profile.id,
      );
      if (!mounted) return;
      setState(() {
        for (final entry in _entries) {
          entry.isPresent = false;
        }
        _summary = null;
        _busy = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<bool> _confirmEditExisting() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Attendance already marked'),
        content: Text(
          'Attendance already marked for ${formatDisplayDate(_selectedDate)}. '
          'Do you want to edit?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, edit'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Future<void> _submit() async {
    if (_entries.isEmpty) return;

    setState(() => _busy = true);

    try {
      final alreadyMarked = await AttendanceService.hasAttendanceForDate(
        classId: widget.profile.classId,
        date: _selectedDate,
      );

      if (!mounted) return;

      if (alreadyMarked) {
        final shouldEdit = await _confirmEditExisting();
        if (!shouldEdit || !mounted) {
          setState(() => _busy = false);
          return;
        }
      }

      await AttendanceService.markAllPresent(
        classId: widget.profile.classId,
        date: _selectedDate,
      );

      final absentIds = _entries
          .where((e) => !e.isPresent)
          .map((e) => e.student.id)
          .toList();

      if (absentIds.isNotEmpty) {
        await AttendanceService.markAllAbsent(
          classId: widget.profile.classId,
          date: _selectedDate,
          studentIds: absentIds,
          staffId: widget.profile.id,
        );
      }

      final summary = AttendanceService.buildSummary(
        totalStudents: _entries.length,
        absentCount: absentIds.length,
        date: _selectedDate,
      );

      if (!mounted) return;

      setState(() {
        _summary = summary;
        _busy = false;
      });

      await _loadMarkedDates();

      if (!mounted) return;

      try {
        await AttendanceAlertService.evaluateAndAlert(
          classId: widget.profile.classId,
          absentStudentIds: absentIds,
        );
      } catch (_) {
        // Alert evaluation is non-blocking; don't disrupt the user flow.
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance submitted successfully')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(context),
                  if (_summary != null) _buildSummaryCard(context, _summary!),
                  _buildBody(),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
          _buildSubmitButton(),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
          child: Text(
            widget.profile.className,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
          child: Text(
            'Present = no record · Absent = saved to database',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white54,
                ),
          ),
        ),
        _buildCalendar(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _loading || _busy || _entries.isEmpty
                      ? null
                      : _markAllPresent,
                  child: const Text('Mark All Present'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: _loading || _busy || _entries.isEmpty
                      ? null
                      : _markAllAbsent,
                  child: const Text('Mark All Absent'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCalendar() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_loadingMarkedDates && _markedDates.isEmpty)
          const LinearProgressIndicator(
            backgroundColor: Color(0xFF1A1D24),
            color: Color(0xFF3F51B5),
          ),
        TableCalendar(
          firstDay: DateTime(2020),
          lastDay: DateTime.now(),
          focusedDay: _focusedDay,
          selectedDayPredicate: (day) => isSameDay(_selectedDate, day),
          calendarFormat: _calendarFormat,
          availableCalendarFormats: const {
            CalendarFormat.month: 'Month',
            CalendarFormat.week: 'Week',
          },
          onDaySelected: (selectedDay, focusedDay) {
            if (!isSameDay(_selectedDate, selectedDay)) {
              setState(() {
                _selectedDate = selectedDay;
                _focusedDay = focusedDay;
              });
              _loadData();
            }
          },
          onFormatChanged: (format) {
            setState(() => _calendarFormat = format);
          },
          onPageChanged: (focusedDay) {
            _focusedDay = focusedDay;
          },
          eventLoader: (day) {
            return _markedDates.contains(dateOnly(day)) ? [true] : [];
          },
          calendarStyle: const CalendarStyle(
            selectedDecoration: BoxDecoration(
              color: Color(0xFF3F51B5),
              shape: BoxShape.circle,
            ),
            todayDecoration: BoxDecoration(
              color: Color(0xFF3F51B5),
              shape: BoxShape.circle,
            ),
            todayTextStyle: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
            selectedTextStyle: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
            defaultTextStyle: TextStyle(color: Colors.white),
            weekendTextStyle: TextStyle(color: Colors.white70),
            markersMaxCount: 1,
            markerDecoration: BoxDecoration(
              color: Colors.greenAccent,
              shape: BoxShape.circle,
            ),
            outsideDaysVisible: false,
          ),
          daysOfWeekStyle: const DaysOfWeekStyle(
            weekdayStyle: TextStyle(color: Colors.white54),
            weekendStyle: TextStyle(color: Colors.white54),
          ),
          headerStyle: HeaderStyle(
            formatButtonVisible: true,
            formatButtonShowsNext: false,
            formatButtonDecoration: BoxDecoration(
              color: const Color(0xFF2A2F3A),
              borderRadius: BorderRadius.circular(8),
            ),
            formatButtonTextStyle: const TextStyle(color: Colors.white70),
            titleCentered: true,
            titleTextStyle: const TextStyle(color: Colors.white, fontSize: 16),
            leftChevronIcon:
                const Icon(Icons.chevron_left, color: Colors.white70),
            rightChevronIcon:
                const Icon(Icons.chevron_right, color: Colors.white70),
            headerPadding: const EdgeInsets.symmetric(vertical: 8),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(BuildContext context, AttendanceSubmitResult s) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Summary',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Text('Present: ${s.presentCount}'),
              Text('Absent: ${s.absentCount}'),
              Text('Total: ${s.total}'),
              Text('Date: ${formatDisplayDate(s.date)}'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading || !_hasLoadedOnce) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _loadData,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.groups_outlined, size: 48, color: Colors.white38),
              const SizedBox(height: 12),
              const Text('No students in this class'),
              const SizedBox(height: 8),
              Text(
                'Add students from the Students tab first.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white54,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < _entries.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: Color(0xFF2A2F3A)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _StudentAttendanceRow(
              rollNumber: _entries[i].student.rollNumber,
              name: _entries[i].student.name,
              isPresent: _entries[i].isPresent,
              enabled: !_busy,
              onChanged: (present) {
                if (present == _entries[i].isPresent) return;
                _toggleStudent(_entries[i], !present);
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSubmitButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: FilledButton(
        onPressed: _loading || _busy || _entries.isEmpty ? null : _submit,
        child: _busy
            ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Submit Attendance'),
      ),
    );
  }
}

class _StudentAttendanceRow extends StatelessWidget {
  const _StudentAttendanceRow({
    required this.rollNumber,
    required this.name,
    required this.isPresent,
    required this.onChanged,
    required this.enabled,
  });

  final String rollNumber;
  final String name;
  final bool isPresent;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: StudentAvatar(name: name),
      title: Text(name),
      subtitle: Text('Roll: $rollNumber'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StatusChip(
            icon: Icons.check_circle,
            selected: isPresent,
            color: Colors.greenAccent,
            onTap: enabled ? () => onChanged(true) : null,
          ),
          const SizedBox(width: 6),
          _StatusChip(
            icon: Icons.cancel,
            selected: !isPresent,
            color: Colors.redAccent,
            onTap: enabled ? () => onChanged(false) : null,
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? color.withValues(alpha: 0.2) : const Color(0xFF1A1D24),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Icon(
            icon,
            size: 22,
            color: selected ? color : Colors.white38,
          ),
        ),
      ),
    );
  }
}

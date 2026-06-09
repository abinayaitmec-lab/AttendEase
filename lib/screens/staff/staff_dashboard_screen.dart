import 'package:flutter/material.dart';

import '../../models/staff_profile.dart';
import '../../services/attendance_test_data_service.dart';
import '../../services/auth_service.dart';
import '../home/role_selection_screen.dart';
import 'tabs/attendance_tab.dart';
import 'tabs/reports_tab.dart';
import 'tabs/students_tab.dart';

class StaffDashboardScreen extends StatefulWidget {
  const StaffDashboardScreen({
    super.key,
    required this.profile,
  });

  final StaffProfile profile;

  @override
  State<StaffDashboardScreen> createState() => _StaffDashboardScreenState();
}

class _StaffDashboardScreenState extends State<StaffDashboardScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;

    final tabs = [
      _HomeTab(profile: profile),
      StudentsTab(profile: profile, isActive: _currentIndex == 1),
      AttendanceTab(profile: profile, isActive: _currentIndex == 2),
      ReportsTab(profile: profile, isActive: _currentIndex == 3),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: tabs,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups),
            label: 'Students',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Attendance',
          ),
          NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}

class _HomeTab extends StatefulWidget {
  const _HomeTab({required this.profile});

  final StaffProfile profile;

  @override
  State<_HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<_HomeTab> {
  bool _generating = false;

  Future<void> _generateTestData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Generate test data?'),
        content: const Text(
          'This will generate 30 days of random attendance '
          'data for all students. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    var progressMessage = 'Preparing...';
    StateSetter? dialogSetState;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          dialogSetState = setDialogState;
          return AlertDialog(
            title: const Text('Generating...'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(progressMessage),
              ],
            ),
          );
        },
      ),
    );

    setState(() => _generating = true);

    try {
      final result = await AttendanceTestDataService.generatePast30Days(
        classId: widget.profile.classId,
        staffId: widget.profile.id,
        onProgress: ({
          required completedBatches,
          required totalBatches,
          required recordsInserted,
        }) {
          progressMessage =
              'Batch $completedBatches of $totalBatches\n$recordsInserted records inserted';
          dialogSetState?.call(() {});
        },
      );

      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      final message = result.daysGenerated == 0
          ? 'All eligible days already have attendance data.'
          : 'Attendance data generated for ${result.daysGenerated} days successfully';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    'assets/images/logo.png',
                    height: 40,
                    width: 40,
                    fit: BoxFit.cover,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: () async {
                    await AuthService.signOut();
                    if (!mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => const RoleSelectionScreen(),
                      ),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Welcome, ${profile.name}',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Class advisor dashboard',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
            ),
            const SizedBox(height: 32),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your class',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: Colors.white54,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      profile.className,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if (profile.department != null) ...[
                      const SizedBox(height: 16),
                      _InfoRow(
                        label: 'Department',
                        value: profile.department!,
                      ),
                    ],
                    if (profile.college != null) ...[
                      const SizedBox(height: 8),
                      _InfoRow(
                        label: 'College',
                        value: profile.college!,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'You manage attendance only for this class.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white54,
                  ),
            ),
            const Spacer(),
            Center(
              child: TextButton.icon(
                onPressed: _generating ? null : _generateTestData,
                icon: const Icon(Icons.science_outlined, size: 18),
                label: const Text('Generate Test Data'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white54,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          '$label: ',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white54,
              ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

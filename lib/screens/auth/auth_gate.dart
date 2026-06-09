import 'package:flutter/material.dart';

import '../../config/supabase_config.dart';
import '../../models/staff_profile.dart';
import '../../models/student_dashboard_data.dart';
import '../../services/auth_service.dart';
import '../../services/student_auth_service.dart';
import '../../services/supabase_service.dart';
import '../home/role_selection_screen.dart';
import '../staff/staff_dashboard_screen.dart';
import '../student/student_dashboard_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key, this.initError});

  final String? initError;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StaffProfile? _staffProfile;
  StudentDashboardData? _studentData;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _resolveSession();
    SupabaseService.client.auth.onAuthStateChange.listen((_) {
      _resolveSession();
    });
  }

  /// App start: Supabase staff session → else saved student → else home.
  Future<void> _resolveSession() async {
    if (widget.initError != null || !SupabaseConfig.isConfigured) {
      setState(() {
        _loading = false;
        _staffProfile = null;
        _studentData = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      // 1) Staff — Supabase Auth persists session across restarts.
      if (AuthService.isLoggedIn) {
        final profile = await AuthService.getCurrentProfile();
        if (!mounted) return;

        if (profile == null) {
          await AuthService.signOut();
        }

        setState(() {
          _staffProfile = profile;
          _studentData = null;
          _loading = false;
        });
        return;
      }

      // 2) Student — roll login stored in shared_preferences.
      if (await StudentAuthService.hasSavedSession()) {
        final studentData = await StudentAuthService.restoreSession();
        if (!mounted) return;

        setState(() {
          _staffProfile = null;
          _studentData = studentData;
          _loading = false;
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _staffProfile = null;
        _studentData = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _staffProfile = null;
        _studentData = null;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.initError != null) {
      return _SetupErrorView(message: widget.initError!);
    }

    if (!SupabaseConfig.isConfigured) {
      return const _SetupErrorView(
        message:
            'Supabase is not configured. Add SUPABASE_URL and SUPABASE_ANON_KEY to .env',
      );
    }

    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null) {
      return _SetupErrorView(
        message: _error!,
        onRetry: _resolveSession,
      );
    }

    if (_staffProfile != null) {
      return StaffDashboardScreen(profile: _staffProfile!);
    }

    if (_studentData != null) {
      return StudentDashboardScreen(initialData: _studentData!);
    }

    return const RoleSelectionScreen();
  }
}

class _SetupErrorView extends StatelessWidget {
  const _SetupErrorView({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
              const SizedBox(height: 16),
              Text(
                'Setup required',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                    ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: onRetry,
                  child: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

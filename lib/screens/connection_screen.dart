import 'package:flutter/material.dart';

import '../config/supabase_config.dart';
import '../services/supabase_service.dart';

class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key, this.initError});

  final String? initError;

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  SupabaseConnectionResult? _result;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    if (widget.initError == null && SupabaseService.isInitialized) {
      _runCheck();
    }
  }

  Future<void> _runCheck() async {
    setState(() {
      _checking = true;
      _result = null;
    });

    final result = await SupabaseService.verifyConnection();

    if (!mounted) return;
    setState(() {
      _result = result;
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final configured = SupabaseConfig.isConfigured;
    final initialized = SupabaseService.isInitialized;
    final initError = widget.initError;

    return Scaffold(
      appBar: AppBar(title: const Text('AttendEase')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.school_outlined, size: 56),
              const SizedBox(height: 16),
              Text(
                'Supabase',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Attendance management for college staff and students.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                    ),
              ),
              const SizedBox(height: 32),
              _StatusTile(
                label: 'Credentials',
                ok: configured,
                detail: configured
                    ? 'URL and anon key loaded'
                    : 'Add .env from .env.example',
              ),
              const SizedBox(height: 12),
              _StatusTile(
                label: 'Client',
                ok: initialized && initError == null,
                detail: initError ??
                    (initialized
                        ? 'Supabase client initialized'
                        : 'Waiting for credentials'),
              ),
              if (_result != null) ...[
                const SizedBox(height: 12),
                _StatusTile(
                  label: 'Database',
                  ok: _result!.success,
                  detail: _result!.message,
                  warning: _result!.schemaMissing,
                ),
              ],
              const Spacer(),
              if (initialized && initError == null)
                FilledButton.icon(
                  onPressed: _checking ? null : _runCheck,
                  icon: _checking
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                  label: Text(_checking ? 'Checking...' : 'Test connection'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({
    required this.label,
    required this.ok,
    required this.detail,
    this.warning = false,
  });

  final String label;
  final bool ok;
  final String detail;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final Color iconColor;
    final IconData icon;
    if (warning) {
      iconColor = Colors.amber;
      icon = Icons.warning_amber_rounded;
    } else if (ok) {
      iconColor = Colors.greenAccent;
      icon = Icons.check_circle_outline;
    } else {
      iconColor = Colors.redAccent;
      icon = Icons.error_outline;
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

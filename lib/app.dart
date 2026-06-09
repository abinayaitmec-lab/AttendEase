import 'package:flutter/material.dart';

import 'screens/auth/auth_gate.dart';
import 'services/entrig_push_service.dart';
import 'theme/app_theme.dart';

class AttendEaseApp extends StatefulWidget {
  const AttendEaseApp({
    super.key,
    this.initError,
  });

  final String? initError;

  @override
  State<AttendEaseApp> createState() => _AttendEaseAppState();
}

class _AttendEaseAppState extends State<AttendEaseApp> {
  @override
  void initState() {
    super.initState();
    EntrigPushService.attachListeners();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AttendEase',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      navigatorKey: EntrigPushService.navigatorKey,
      scaffoldMessengerKey: EntrigPushService.scaffoldMessengerKey,
      home: AuthGate(initError: widget.initError),
    );
  }
}

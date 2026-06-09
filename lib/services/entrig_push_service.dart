import 'dart:async';

import 'package:entrig/entrig.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../screens/student/student_dashboard_screen.dart';
import 'student_auth_service.dart';
import 'supabase_service.dart';

/// Entrig push setup: listeners, Supabase Auth device sync, student registration.
class EntrigPushService {
  EntrigPushService._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  static StreamSubscription<NotificationEvent>? _foregroundSub;
  static StreamSubscription<NotificationEvent>? _openedSub;
  static StreamSubscription<AuthState>? _authSub;

  static void attachListeners() {
    _foregroundSub?.cancel();
    _openedSub?.cancel();
    _authSub?.cancel();

    _foregroundSub = Entrig.foregroundNotifications.listen(_onForeground);
    _openedSub = Entrig.onNotificationOpened.listen((_) {
      openStudentDashboard();
    });

    _authSub = SupabaseService.client.auth.onAuthStateChange.listen((state) {
      final userId = state.session?.user.id;
      switch (state.event) {
        case AuthChangeEvent.signedIn:
          if (userId != null) {
            Entrig.register(userId: userId);
          }
        case AuthChangeEvent.signedOut:
          Entrig.unregister();
        default:
          break;
      }
    });
  }

  static void _onForeground(NotificationEvent event) {
    final message = event.body.isEmpty
        ? event.title
        : '${event.title}\n${event.body}';
    if (message.isEmpty) return;

    scaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  static Future<void> registerStudent(String studentId) async {
    await Entrig.register(userId: studentId);
  }

  static Future<void> unregister() async {
    await Entrig.unregister();
  }

  static Future<void> openStudentDashboard() async {
    final data = await StudentAuthService.restoreSession();
    if (data == null) return;

    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => StudentDashboardScreen(initialData: data),
      ),
      (_) => false,
    );
  }
}

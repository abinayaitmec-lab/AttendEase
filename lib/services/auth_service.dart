import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/staff_profile.dart';
import 'supabase_service.dart';

class AuthService {
  AuthService._();

  static SupabaseClient get _client => SupabaseService.client;

  static Session? get currentSession => _client.auth.currentSession;

  static bool get isLoggedIn => currentSession != null;

  static Stream<AuthState> get authStateChanges =>
      _client.auth.onAuthStateChange;

  static Future<StaffProfile?> getCurrentProfile() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return null;

    final data = await _client
        .from('staff_profiles')
        .select('*, classes(id, name, created_at)')
        .eq('id', userId)
        .maybeSingle();

    if (data == null) return null;
    return StaffProfile.fromJson(data);
  }

  static const String classAlreadyExistsMessage =
      'Class already exists. This class already has an advisor.';

  /// Case-insensitive: IT-A and it-a count as the same class.
  static Future<bool> isClassNameTaken(String className) async {
    final trimmed = className.trim();
    if (trimmed.isEmpty) return false;

    try {
      final taken = await _client.rpc(
        'is_class_name_taken',
        params: {'class_name': trimmed},
      );
      return taken == true;
    } on PostgrestException {
      final existing = await _client
          .from('classes')
          .select('id')
          .ilike('name', trimmed)
          .maybeSingle();
      return existing != null;
    }
  }

  static Future<void> registerStaff({
    required String fullName,
    required String email,
    required String password,
    required String department,
    required String college,
    required String className,
  }) async {
    final trimmedClass = className.trim();

    if (await isClassNameTaken(trimmedClass)) {
      throw AuthException(classAlreadyExistsMessage);
    }

    final authResponse = await _client.auth.signUp(
      email: email.trim(),
      password: password,
    );

    final user = authResponse.user;
    if (user == null) {
      throw const AuthException('Registration failed. Please try again.');
    }

    if (authResponse.session == null) {
      throw const AuthException(
        'Account created. Confirm your email in Supabase, then sign in.',
      );
    }

    final String classId = await _createClass(trimmedClass);

    try {
      await _client.from('staff_profiles').insert({
        'id': user.id,
        'name': fullName.trim(),
        'email': email.trim(),
        'department': department.trim(),
        'college': college.trim(),
        'class_id': classId,
      });
    } catch (e) {
      await _client.from('classes').delete().eq('id', classId);
      rethrow;
    }
  }

  static Future<String> _createClass(String className) async {
    try {
      final classId = await _client.rpc<String>(
        'create_class_for_registration',
        params: {'class_name': className},
      );
      return classId;
    } on PostgrestException catch (e) {
      if (_isClassExistsError(e)) {
        throw AuthException(classAlreadyExistsMessage);
      }
      if (e.code == 'PGRST202' ||
          e.message.contains('create_class_for_registration')) {
        if (await isClassNameTaken(className)) {
          throw AuthException(classAlreadyExistsMessage);
        }
        final classRow = await _client
            .from('classes')
            .insert({'name': className})
            .select('id')
            .single();
        return classRow['id'] as String;
      }
      rethrow;
    }
  }

  static bool _isClassExistsError(PostgrestException e) {
    return e.code == '23505' ||
        e.message.toLowerCase().contains('class already exists') ||
        e.message.contains('classes_name_lower_unique');
  }

  static Future<StaffProfile> loginStaff({
    required String email,
    required String password,
  }) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final profile = await getCurrentProfile();
    if (profile == null) {
      await _client.auth.signOut();
      throw const AuthException(
        'Staff profile not found. Please contact support.',
      );
    }

    return profile;
  }

  static Future<void> signOut() async {
    await _client.auth.signOut();
  }
}

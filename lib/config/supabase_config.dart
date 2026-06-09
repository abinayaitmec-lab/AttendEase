import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Supabase credentials from `--dart-define`, `.env`, or [defaultUrl].
class SupabaseConfig {
  /// AttendEase project — must match Supabase dashboard URL exactly.
  static const String defaultUrl =
      'https://jfopglqibsiabwqkpums.supabase.co';

  static const String defaultAnonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Impmb3BnbHFpYnNpYWJ3cWtwdW1zIiwicm9sZSI6ImFub24iLCJpYXQiOjE3Nzk0NDcxMDIsImV4cCI6MjA5NTAyMzEwMn0.LspJQf9D-0Rxn_agr8vQuq5374EnTD1ePPbZtz66kX4';

  static const String _urlFromDefine = String.fromEnvironment('SUPABASE_URL');
  static const String _anonKeyFromDefine =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static String get url {
    if (_urlFromDefine.isNotEmpty) {
      return _normalizeUrl(_urlFromDefine);
    }
    if (dotenv.isInitialized) {
      final fromEnv = dotenv.env['SUPABASE_URL']?.trim() ?? '';
      if (fromEnv.isNotEmpty) return _normalizeUrl(fromEnv);
    }
    return defaultUrl;
  }

  static String get anonKey {
    if (_anonKeyFromDefine.isNotEmpty) return _anonKeyFromDefine;
    if (dotenv.isInitialized) {
      final fromEnv = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';
      if (fromEnv.isNotEmpty) return fromEnv;
    }
    return defaultAnonKey;
  }

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  /// Fixes common typo: jfopglqibs**ib** → jfopglqib**siab**
  static String _normalizeUrl(String value) {
    return value.replaceAll(
      'jfopglqibsibwqkpums',
      'jfopglqibsiabwqkpums',
    );
  }
}

class SupabaseConfigException implements Exception {
  SupabaseConfigException(this.message);

  final String message;

  @override
  String toString() => message;
}

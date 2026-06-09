import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Central access point for the Supabase client.
class SupabaseService {
  SupabaseService._();

  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static SupabaseClient get client => Supabase.instance.client;

  static Future<void> initialize() async {
    if (!SupabaseConfig.isConfigured) {
      throw SupabaseConfigException(
        'Missing SUPABASE_URL or SUPABASE_ANON_KEY.\n'
        'Copy .env.example to .env and add your Supabase project credentials.',
      );
    }

    assert(
      SupabaseConfig.url.contains('jfopglqibsiabwqkpums'),
      'Wrong Supabase URL: ${SupabaseConfig.url}',
    );

    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
    _initialized = true;
  }

  /// Verifies the client can reach Supabase and optionally query a table.
  static Future<SupabaseConnectionResult> verifyConnection() async {
    if (!_initialized) {
      return SupabaseConnectionResult(
        success: false,
        message: 'Supabase is not initialized.',
      );
    }

    try {
      await client.from('classes').select('id').limit(1);
      return const SupabaseConnectionResult(
        success: true,
        message: 'Connected to Supabase. Database tables are reachable.',
      );
    } on PostgrestException catch (e) {
      if (e.code == '42P01' ||
          e.message.contains('does not exist') ||
          e.code == 'PGRST205') {
        return const SupabaseConnectionResult(
          success: true,
          message:
              'Connected to Supabase. Run supabase/schema.sql to create tables.',
          schemaMissing: true,
        );
      }
      return SupabaseConnectionResult(
        success: false,
        message: 'Database error: ${e.message}',
      );
    } catch (e) {
      return SupabaseConnectionResult(
        success: false,
        message: 'Connection failed: $e',
      );
    }
  }
}

class SupabaseConnectionResult {
  const SupabaseConnectionResult({
    required this.success,
    required this.message,
    this.schemaMissing = false,
  });

  final bool success;
  final String message;
  final bool schemaMissing;
}

import 'package:supabase_flutter/supabase_flutter.dart';

String authErrorMessage(Object error) {
  final text = error.toString();

  if (error is AuthException) {
    return error.message;
  }

  if (text.contains('Class already exists') ||
      text.contains('classes_name_lower_unique') ||
      (error is PostgrestException && error.code == '23505')) {
    return 'Class already exists. This class already has an advisor.';
  }

  if (error is PostgrestException) {
    if (error.code == '42501' ||
        text.contains('row-level security policy')) {
      return 'Database permission error.\n\n'
          'In Supabase → SQL Editor, run the file:\n'
          'supabase/fix_rls_registration.sql\n\n'
          'Then try registering again.';
    }
    return error.message;
  }

  if (text.contains('Failed to fetch') ||
      text.contains('SocketException') ||
      text.contains('ClientException')) {
    return 'Cannot reach Supabase server.\n\n'
        '• Check phone/emulator internet connection\n'
        '• In Supabase Dashboard → Project Settings → API, copy the exact Project URL into `.env` as SUPABASE_URL\n'
        '• Ensure the project is active (not paused or deleted)\n'
        '• Restart the app after updating `.env`';
  }

  if (text.contains('User already registered') ||
      text.contains('already been registered')) {
    return 'This email is already registered. Please sign in instead.';
  }

  return text.replaceFirst('Exception: ', '');
}

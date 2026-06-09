import 'package:entrig/entrig.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'config/entrig_config.dart';
import 'services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // .env is optional when using --dart-define.
  }

  String? initError;
  try {
    await SupabaseService.initialize();
    if (EntrigConfig.isConfigured) {
      await Entrig.init(apiKey: EntrigConfig.apiKey);
    }
  } catch (e) {
    initError = e.toString();
  }

  runApp(AttendEaseApp(initError: initError));
}

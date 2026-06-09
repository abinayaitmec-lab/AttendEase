import 'package:flutter_dotenv/flutter_dotenv.dart';

class EntrigConfig {
  static const String _apiKeyFromDefine =
      String.fromEnvironment('ENTRIG_API_KEY');

  static const String defaultApiKey =
      'sk-proj-b2b00f95-ad478c4ef9a9917f420ed1000edf3b5b1272b2ff740c76ed1495ecd6650a58cb';

  static String get apiKey {
    if (_apiKeyFromDefine.isNotEmpty) return _apiKeyFromDefine;
    if (dotenv.isInitialized) {
      final fromEnv = dotenv.env['ENTRIG_API_KEY']?.trim() ?? '';
      if (fromEnv.isNotEmpty) return fromEnv;
    }
    return defaultApiKey;
  }

  static bool get isConfigured => apiKey.isNotEmpty;
}

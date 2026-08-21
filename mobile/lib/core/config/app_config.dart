import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Public, client-safe configuration for the Nutrivoya mobile app.
///
/// Values are loaded from `.env` (see `.env.example`) via `flutter_dotenv`.
/// Only public values belong here — never service-role keys, API secrets, or
/// provider secrets. Those must live server-side only.
class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabaseAnonKey,
    required this.apiBaseUrl,
    required this.livekitUrl,
  });

  /// Builds an [AppConfig] from the loaded `.env` file.
  ///
  /// When a variable is missing it falls back to an empty string so the app
  /// can still boot in development and surface a clear configuration error
  /// to the developer/user rather than crashing at startup.
  factory AppConfig.fromEnvironment() {
    return AppConfig(
      supabaseUrl: _read('SUPABASE_URL'),
      supabaseAnonKey: _read('SUPABASE_ANON_KEY'),
      apiBaseUrl: _read('API_BASE_URL'),
      livekitUrl: _read('LIVEKIT_URL'),
    );
  }

  final String supabaseUrl;
  final String supabaseAnonKey;
  final String apiBaseUrl;
  final String livekitUrl;

  /// Whether the minimum Supabase configuration is present.
  bool get isSupabaseConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static String _read(String key) {
    if (!dotenv.isInitialized) return '';
    final value = dotenv.maybeGet(key);
    return value?.trim() ?? '';
  }
}

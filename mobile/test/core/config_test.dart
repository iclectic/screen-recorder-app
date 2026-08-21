import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivoya/core/config/app_config.dart';

void main() {
  setUpAll(() async {
    // dotenv is a singleton; load the committed example file so the env map
    // is initialised, then override individual values per test.
    await dotenv.load(fileName: '.env.example');
  });

  test('AppConfig reads values from environment', () {
    dotenv.env['SUPABASE_URL'] = 'https://example.supabase.co';
    dotenv.env['SUPABASE_ANON_KEY'] = 'anon-key';
    dotenv.env['API_BASE_URL'] = 'https://api.nutrivoya.com';
    dotenv.env['LIVEKIT_URL'] = 'wss://livekit.example';

    final config = AppConfig.fromEnvironment();
    expect(config.supabaseUrl, 'https://example.supabase.co');
    expect(config.supabaseAnonKey, 'anon-key');
    expect(config.apiBaseUrl, 'https://api.nutrivoya.com');
    expect(config.livekitUrl, 'wss://livekit.example');
    expect(config.isSupabaseConfigured, isTrue);
  });

  test('AppConfig reports not configured when values missing', () {
    dotenv.env.clear();
    final config = AppConfig.fromEnvironment();
    expect(config.isSupabaseConfigured, isFalse);
  });
}

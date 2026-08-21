import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thin wrapper around `flutter_secure_storage` so the rest of the app never
/// touches the package directly. Only non-secret, locally-persisted values
/// (such as the Supabase session hint or user preferences) belong here.
///
/// Never store passwords. Never store service-role keys or provider secrets.
class SecureStorageService {
  SecureStorageService({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const _keySessionHint = 'nutrivoya.session.hint';
  static const _keyThemeMode = 'nutrivoya.theme.mode';

  Future<void> writeSessionHint(String value) =>
      _storage.write(key: _keySessionHint, value: value);

  Future<String?> readSessionHint() => _storage.read(key: _keySessionHint);

  Future<void> deleteSessionHint() => _storage.delete(key: _keySessionHint);

  Future<void> writeThemeMode(String value) =>
      _storage.write(key: _keyThemeMode, value: value);

  Future<String?> readThemeMode() => _storage.read(key: _keyThemeMode);
}

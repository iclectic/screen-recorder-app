import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;

import '../config/app_config.dart';
import '../storage/secure_storage_service.dart';
import '../../features/auth/application/auth_controller.dart';
import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/supabase_auth_repository.dart';

/// Public, client-safe application configuration loaded from `.env`.
final appConfigProvider = Provider<AppConfig>((ref) {
  return AppConfig.fromEnvironment();
});

/// Whether Supabase has been configured with real (non-placeholder) values.
final isSupabaseConfiguredProvider = Provider<bool>((ref) {
  return ref.watch(appConfigProvider).isSupabaseConfigured;
});

/// The shared Supabase client. Initialised once in `main.dart` via
/// `Supabase.initialize`; this provider simply exposes the singleton.
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Secure storage for locally-persisted, non-secret values.
final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

/// Authentication repository backed by Supabase.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final configured = ref.watch(isSupabaseConfiguredProvider);
  return SupabaseAuthRepository(client: client, configured: configured);
});

/// Application-wide authentication state.
final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) {
    final repository = ref.watch(authRepositoryProvider);
    return AuthController(repository);
  },
);

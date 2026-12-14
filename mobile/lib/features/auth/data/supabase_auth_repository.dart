import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart'
    hide AuthState, AuthApiException;

import '../../../core/api/api_exception.dart';
import '../../../core/models/user_profile.dart';
import 'auth_repository.dart';

/// Supabase-backed implementation of [AuthRepository].
///
/// Uses `supabase_flutter` for auth and reads the `profiles` table for display
/// name / avatar. Only the anon key is used; no service-role key is ever
/// referenced from the client.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({
    required SupabaseClient client,
    this.configured = true,
  }) : _client = client;

  final SupabaseClient _client;

  /// False when the public project URL and anon key are missing.
  final bool configured;

  static const authRedirect = 'nimiteim://auth';

  UserProfile? _cachedUser;

  @override
  UserProfile? get currentUser => _cachedUser;

  @override
  Stream<UserProfile?> get authStateChanges {
    // Map Supabase auth state changes into UserProfile stream, fetching the
    // profile row whenever the auth user changes.
    return _client.auth.onAuthStateChange.asyncMap((event) async {
      final authUser = event.session?.user;
      if (authUser == null) {
        _cachedUser = null;
        return null;
      }
      _cachedUser = await _fetchProfile(authUser.id, authUser);
      return _cachedUser;
    });
  }

  @override
  Future<void> restoreSession() async {
    final session = _client.auth.currentSession;
    if (session == null) return;
    final authUser = session.user;
    _cachedUser = await _fetchProfile(authUser.id, authUser);
  }

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final res = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final authUser = res.user;
      if (authUser == null) {
        return const AuthResult(error: 'Sign in failed. Please try again.');
      }
      final profile = await _fetchProfile(authUser.id, authUser);
      _cachedUser = profile;
      return AuthResult(user: profile);
    } on AuthApiException {
      rethrow;
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    try {
      final res = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'display_name': displayName.trim()},
      );
      final authUser = res.user;
      if (authUser == null) {
        return const AuthResult(
          error: 'Could not create your account. Please try again.',
        );
      }
      // Profile row is created by a Supabase trigger on auth.user; if it is
      // not present yet we fall back to a local representation.
      UserProfile? profile;
      try {
        profile = await _fetchProfile(authUser.id, authUser);
      } catch (_) {
        profile = UserProfile(id: authUser.id, displayName: displayName.trim());
      }
      _cachedUser = profile;
      return AuthResult(user: profile);
    } on AuthApiException {
      rethrow;
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> signInWithProvider(AccountProvider provider) async {
    final blocked = blockedProviderSignIn(
      configured: configured,
      provider: provider,
    );
    if (blocked != null) return blocked;
    final oauth = switch (provider) {
      AccountProvider.google => OAuthProvider.google,
      AccountProvider.apple => OAuthProvider.apple,
      AccountProvider.microsoft => OAuthProvider.azure,
      AccountProvider.email => OAuthProvider.google,
    };
    try {
      final opened = await _client.auth.signInWithOAuth(
        oauth,
        redirectTo: authRedirect,
      );
      if (!opened) {
        return AuthResult(error: 'Could not open ${provider.label} sign in.');
      }
      return const AuthResult(openedProvider: true);
    } on AuthApiException {
      rethrow;
    } catch (e) {
      throw mapAuthError(e);
    }
  }

  @override
  Future<void> signOut() async {
    _cachedUser = null;
    await _client.auth.signOut();
  }

  Future<UserProfile> _fetchProfile(String userId, User authUser) async {
    try {
      final row = await _client
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (row != null) {
        return UserProfile.fromJson(row);
      }
    } catch (_) {
      // Fall through to a derived profile if the table is not reachable.
    }
    final metaName = (authUser.userMetadata?['display_name'] as String?) ?? '';
    return UserProfile(
      id: userId,
      displayName: metaName.isNotEmpty ? metaName : (authUser.email ?? ''),
      email: authUser.email,
    );
  }
}

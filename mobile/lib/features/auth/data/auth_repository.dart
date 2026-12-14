import '../../../core/api/api_exception.dart';
import '../../../core/models/user_profile.dart';

/// Who the person used to sign in. Email uses a password. The others open
/// that provider. Recording does not require any of them.
enum AccountProvider { email, google, apple, microsoft }

extension AccountProviderLabel on AccountProvider {
  String get label => switch (this) {
    AccountProvider.email => 'Email',
    AccountProvider.google => 'Google',
    AccountProvider.apple => 'Apple',
    AccountProvider.microsoft => 'Microsoft',
  };
}

/// Shown when the public Supabase keys are missing. No provider is contacted.
const signInNotConfigured =
    'Sign in is not configured yet. Add the Supabase keys to enable Google, Apple, Microsoft, and email.';

/// The result of an authentication operation.
class AuthResult {
  const AuthResult({this.user, this.error, this.openedProvider = false});
  final UserProfile? user;
  final String? error;

  /// The provider's page was opened. The session arrives when they return.
  final bool openedProvider;

  bool get isSuccess => user != null && error == null;
}

/// Refuses provider sign-in before any network call when the project is missing.
AuthResult? blockedProviderSignIn({
  required bool configured,
  required AccountProvider provider,
}) {
  if (!configured) return const AuthResult(error: signInNotConfigured);
  if (provider == AccountProvider.email) {
    return const AuthResult(
      error: 'Use email and a password for this sign in.',
    );
  }
  return null;
}

/// Abstract authentication contract for Nimiteim.
///
/// The Supabase implementation lives in [SupabaseAuthRepository]. Keeping this
/// behind an interface means the auth provider can be swapped or mocked in
/// tests without touching controllers or UI.
abstract class AuthRepository {
  /// The currently signed-in user, or null when unauthenticated.
  UserProfile? get currentUser;

  /// Stream of authentication state changes.
  Stream<UserProfile?> get authStateChanges;

  /// Restores a previously persisted session, if any.
  Future<void> restoreSession();

  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  });

  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  });

  /// Opens Google, Apple, or Microsoft. Email is refused here.
  Future<AuthResult> signInWithProvider(AccountProvider provider);

  Future<void> signOut();
}

/// Converts provider-level errors into user-friendly [AuthApiException]s.
AuthApiException mapAuthError(Object error) {
  final message = error.toString().toLowerCase();
  if (message.contains('invalid credentials') ||
      message.contains('invalid login')) {
    return const AuthApiException('Incorrect email or password.');
  }
  if (message.contains('already registered') ||
      message.contains('already been registered') ||
      message.contains('user already registered')) {
    return const AuthApiException('An account already exists for this email.');
  }
  if (message.contains('network') ||
      message.contains('failed to host') ||
      message.contains('socket')) {
    return const AuthApiException(
      'Could not reach Nimiteim. Check your connection and try again.',
    );
  }
  return AuthApiException('Something went wrong. Please try again.');
}

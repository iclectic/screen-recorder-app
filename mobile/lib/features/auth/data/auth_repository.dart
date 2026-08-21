import '../../../core/api/api_exception.dart';
import '../../../core/models/user_profile.dart';

/// The result of an authentication operation.
class AuthResult {
  const AuthResult({this.user, this.error});
  final UserProfile? user;
  final String? error;

  bool get isSuccess => user != null && error == null;
}

/// Abstract authentication contract for Nutrivoya.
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
      'Could not reach Nutrivoya. Check your connection and try again.',
    );
  }
  return AuthApiException('Something went wrong. Please try again.');
}

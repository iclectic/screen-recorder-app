import 'dart:async';

import 'package:nimiteim/core/api/api_exception.dart';
import 'package:nimiteim/core/models/user_profile.dart';
import 'package:nimiteim/features/auth/data/auth_repository.dart';

/// A fake [AuthRepository] for tests. Controls emitted auth state and
/// records calls so controllers can be exercised without Supabase.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({UserProfile? initialUser}) : _currentUser = initialUser;

  UserProfile? _currentUser;
  final _controller = StreamController<UserProfile?>.broadcast();

  final List<Map<String, String>> signInCalls = [];
  final List<Map<String, String>> signUpCalls = [];
  final List<AccountProvider> providerCalls = [];
  int signOutCalls = 0;
  String? providerError;

  void emit(UserProfile? user) {
    _currentUser = user;
    _controller.add(user);
  }

  @override
  UserProfile? get currentUser => _currentUser;

  @override
  Stream<UserProfile?> get authStateChanges async* {
    // Emit the current value immediately so subscribers transition out of the
    // initial "unknown" state, mirroring Supabase's initial auth event.
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<void> restoreSession() async {}

  @override
  Future<AuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    signInCalls.add({'email': email, 'password': password});
    if (failSignIn) {
      throw const AuthApiException('Incorrect email or password.');
    }
    final user = UserProfile(id: 'u1', displayName: 'James', email: email);
    _currentUser = user;
    return AuthResult(user: user);
  }

  @override
  Future<AuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    signUpCalls.add({
      'email': email,
      'password': password,
      'displayName': displayName,
    });
    if (failSignUp) {
      throw const AuthApiException('An account already exists for this email.');
    }
    final user = UserProfile(id: 'u1', displayName: displayName, email: email);
    _currentUser = user;
    return AuthResult(user: user);
  }

  @override
  Future<AuthResult> signInWithProvider(AccountProvider provider) async {
    providerCalls.add(provider);
    if (providerError != null) return AuthResult(error: providerError);
    return const AuthResult(openedProvider: true);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _currentUser = null;
    _controller.add(null);
  }

  bool failSignIn = false;
  bool failSignUp = false;

  void dispose() => _controller.close();
}

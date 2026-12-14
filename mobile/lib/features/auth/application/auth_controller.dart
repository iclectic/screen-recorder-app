import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/models/user_profile.dart';
import '../data/auth_repository.dart';

export '../data/auth_repository.dart' show AccountProvider;

/// UI-facing authentication state.
class AuthState {
  const AuthState({this.user, this.status = AuthStatus.unknown, this.error});

  final UserProfile? user;
  final AuthStatus status;
  final String? error;

  bool get isAuthenticated =>
      user != null && status == AuthStatus.authenticated;
  bool get isUnauthenticated =>
      status == AuthStatus.unauthenticated && user == null;

  AuthState copyWith({
    UserProfile? user,
    AuthStatus? status,
    String? error,
    bool clearUser = false,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      status: status ?? this.status,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

enum AuthStatus { unknown, authenticated, unauthenticated }

/// Controls authentication state for the whole app.
///
/// Listens to the repository's [AuthRepository.authStateChanges] so session
/// restoration and sign-out are reflected automatically.
class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repository) : super(const AuthState()) {
    _repository.restoreSession().catchError((_) {});
    _subscription = _repository.authStateChanges.listen(_onAuthChanged);
  }

  final AuthRepository _repository;
  late final StreamSubscription<UserProfile?> _subscription;

  void _onAuthChanged(UserProfile? user) {
    if (user != null) {
      state = AuthState(user: user, status: AuthStatus.authenticated);
    } else {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    state = state.copyWith(status: AuthStatus.unknown, clearError: true);
    try {
      final result = await _repository.signInWithEmail(
        email: email,
        password: password,
      );
      if (result.isSuccess) {
        state = AuthState(user: result.user, status: AuthStatus.authenticated);
        return true;
      }
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: result.error,
      );
      return false;
    } on AuthApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: 'Something went wrong. Please try again.',
      );
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String displayName,
  }) async {
    state = state.copyWith(status: AuthStatus.unknown, clearError: true);
    try {
      final result = await _repository.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
      );
      if (result.isSuccess) {
        state = AuthState(user: result.user, status: AuthStatus.authenticated);
        return true;
      }
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: result.error,
      );
      return false;
    } on AuthApiException catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        error: 'Could not create your account. Please try again.',
      );
      return false;
    }
  }

  Future<bool> signInWithProvider(AccountProvider provider) async {
    state = state.copyWith(clearError: true);
    try {
      final result = await _repository.signInWithProvider(provider);
      if (result.error != null) {
        state = state.copyWith(
          status: state.user == null
              ? AuthStatus.unauthenticated
              : state.status,
          error: result.error,
        );
        return false;
      }
      if (result.user != null) {
        state = AuthState(user: result.user, status: AuthStatus.authenticated);
      }
      return true;
    } on AuthApiException catch (e) {
      state = state.copyWith(
        status: state.user == null ? AuthStatus.unauthenticated : state.status,
        error: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        status: state.user == null ? AuthStatus.unauthenticated : state.status,
        error: 'Something went wrong. Please try again.',
      );
      return false;
    }
  }

  Future<void> signOut() async {
    await _repository.signOut();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    if (state.error != null) {
      state = state.copyWith(clearError: true);
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

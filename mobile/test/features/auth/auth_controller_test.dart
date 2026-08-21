import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivoya/core/models/user_profile.dart';
import 'package:nutrivoya/core/services/providers.dart';

import '../../helpers/fake_repositories.dart';

void main() {
  late FakeAuthRepository repository;

  setUp(() {
    repository = FakeAuthRepository();
  });

  ProviderContainer makeContainer() {
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('signIn success sets authenticated state and records call', () async {
    final container = makeContainer();
    final controller = container.read(authControllerProvider.notifier);

    final ok = await controller.signIn(
      email: 'james@example.com',
      password: 'password123',
    );

    expect(ok, isTrue);
    final state = container.read(authControllerProvider);
    expect(state.isAuthenticated, isTrue);
    expect(state.user?.email, 'james@example.com');
    expect(repository.signInCalls, hasLength(1));
  });

  test('signIn failure sets unauthenticated state with error', () async {
    repository.failSignIn = true;
    final container = makeContainer();
    final controller = container.read(authControllerProvider.notifier);

    final ok = await controller.signIn(
      email: 'james@example.com',
      password: 'wrong',
    );

    expect(ok, isFalse);
    final state = container.read(authControllerProvider);
    expect(state.isAuthenticated, isFalse);
    expect(state.error, 'Incorrect email or password.');
  });

  test('signUp success sets authenticated state', () async {
    final container = makeContainer();
    final controller = container.read(authControllerProvider.notifier);

    final ok = await controller.signUp(
      email: 'new@example.com',
      password: 'password123',
      displayName: 'New User',
    );

    expect(ok, isTrue);
    final state = container.read(authControllerProvider);
    expect(state.isAuthenticated, isTrue);
    expect(state.user?.displayName, 'New User');
  });

  test('signOut clears user', () async {
    final container = makeContainer();
    final controller = container.read(authControllerProvider.notifier);

    await controller.signIn(email: 'a@b.com', password: 'password123');
    expect(container.read(authControllerProvider).isAuthenticated, isTrue);

    await controller.signOut();
    expect(container.read(authControllerProvider).isAuthenticated, isFalse);
    expect(repository.signOutCalls, 1);
  });

  test('authStateChanges reflects emitted user', () async {
    final container = makeContainer();
    // Read to instantiate controller and subscribe.
    container.read(authControllerProvider);

    final user = UserProfile(id: 'u2', displayName: 'Michelle');
    repository.emit(user);

    // Allow the stream listener to process.
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(authControllerProvider).user?.displayName,
      'Michelle',
    );
  });
}

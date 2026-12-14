import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/features/auth/data/auth_repository.dart';
import 'package:nimiteim/features/auth/presentation/login_page.dart';

import '../../helpers/fake_repositories.dart';
import '../../helpers/test_overrides.dart';

void main() {
  testWidgets('LoginPage shows Nimiteim branding and sign in button', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    final container = makeTestContainer(authRepository: auth);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LoginPage()),
      ),
    );
    // Allow the fake auth stream to emit its initial value so the form's
    // loading state clears and the Sign In button becomes tappable.
    await tester.pumpAndSettle();

    expect(find.text('nimiteim'), findsOneWidget);
    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Google'), findsOneWidget);
    expect(find.text('Apple'), findsOneWidget);
    expect(find.text('Microsoft'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Sign In'), findsOneWidget);
    expect(find.text('New to Nimiteim?'), findsOneWidget);
  });

  testWidgets('LoginPage validates empty email and password', (tester) async {
    final auth = FakeAuthRepository();
    final container = makeTestContainer(authRepository: auth);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();

    final signIn = find.widgetWithText(FilledButton, 'Sign In');
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pump();

    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter your password.'), findsOneWidget);
    expect(auth.signInCalls, isEmpty);
  });

  testWidgets('LoginPage submits valid credentials', (tester) async {
    final auth = FakeAuthRepository();
    final container = makeTestContainer(authRepository: auth);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'james@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    final signIn = find.widgetWithText(FilledButton, 'Sign In');
    await tester.ensureVisible(signIn);
    await tester.tap(signIn);
    await tester.pump();

    expect(auth.signInCalls, hasLength(1));
    expect(auth.signInCalls.single['email'], 'james@example.com');
  });

  testWidgets('LoginPage asks Google to open and does not send a password', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    final container = makeTestContainer(authRepository: auth);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LoginPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Google'));
    await tester.pump();

    expect(auth.providerCalls, [AccountProvider.google]);
    expect(auth.signInCalls, isEmpty);
  });
}

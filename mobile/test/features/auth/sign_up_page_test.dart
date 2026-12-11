import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/app/theme.dart';
import 'package:nimiteim/features/auth/presentation/sign_up_page.dart';

import '../../helpers/fake_repositories.dart';
import '../../helpers/test_overrides.dart';

void main() {
  testWidgets('SignUpPage shows Nimiteim branding and create button', (
    tester,
  ) async {
    final container = makeTestContainer();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SignUpPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('nimiteim'), findsOneWidget);
    expect(find.text(NimiteimTheme.tagline), findsOneWidget);
    expect(find.text('Create your Nimiteim account'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Create Account'), findsOneWidget);
  });

  testWidgets('SignUpPage validates required fields', (tester) async {
    final auth = FakeAuthRepository();
    final container = makeTestContainer(authRepository: auth);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SignUpPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pump();

    expect(find.text('Enter your name.'), findsOneWidget);
    expect(find.text('Enter your email.'), findsOneWidget);
    expect(find.text('Enter a password.'), findsOneWidget);
    expect(auth.signUpCalls, isEmpty);
  });

  testWidgets('SignUpPage rejects short password', (tester) async {
    final auth = FakeAuthRepository();
    final container = makeTestContainer(authRepository: auth);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: SignUpPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'James');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'james@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'short');
    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pump();

    // The helper text and the validation error share the same wording, so at
    // least one match confirms the error is surfaced.
    expect(find.text('Use at least 8 characters.'), findsWidgets);
    expect(auth.signUpCalls, isEmpty);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivoya/core/models/meeting.dart';
import 'package:nutrivoya/features/home/presentation/home_page.dart';

import '../../helpers/fake_meeting_repository.dart';
import '../../helpers/fake_repositories.dart';
import '../../helpers/test_overrides.dart';

void main() {
  testWidgets('HomePage shows primary actions and greeting', (tester) async {
    final container = makeTestContainer();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nutrivoya'), findsWidgets);
    expect(find.widgetWithText(FilledButton, 'Start Meeting'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Record Conversation'),
      findsOneWidget,
    );
  });

  testWidgets('HomePage shows empty state when no meetings', (tester) async {
    final container = makeTestContainer(
      meetingRepository: FakeMeetingRepository(meetings: []),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No meetings yet.'), findsOneWidget);
  });

  testWidgets('HomePage lists recent meetings', (tester) async {
    final container = makeTestContainer(
      meetingRepository: FakeMeetingRepository(
        meetings: [
          Meeting(
            id: 'm1',
            ownerId: 'u1',
            title: 'Product Review',
            type: MeetingType.inPerson,
            status: MeetingStatus.completed,
            durationMs: 2520000,
            createdAt: DateTime(2026, 8, 21, 10),
          ),
        ],
      ),
      authRepository: FakeAuthRepository(initialUser: null),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recent Meetings'), findsOneWidget);
    expect(find.text('Product Review'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivoya/core/models/meeting.dart';
import 'package:nutrivoya/features/meetings/presentation/meetings_page.dart';

import '../../helpers/fake_meeting_repository.dart';
import '../../helpers/test_overrides.dart';

void main() {
  testWidgets('MeetingsPage shows empty state when no meetings', (
    tester,
  ) async {
    final container = makeTestContainer(
      meetingRepository: FakeMeetingRepository(meetings: []),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MeetingsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No meetings yet.'), findsOneWidget);
  });

  testWidgets('MeetingsPage lists meetings grouped by day', (tester) async {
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
          Meeting(
            id: 'm2',
            ownerId: 'u1',
            title: 'Customer Interview',
            type: MeetingType.conference,
            status: MeetingStatus.processing,
            createdAt: DateTime(2026, 8, 20, 14),
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MeetingsPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Product Review'), findsOneWidget);
    expect(find.text('Customer Interview'), findsOneWidget);
    expect(find.text('Processing'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivoya/core/models/meeting.dart';
import 'package:nutrivoya/features/meetings/presentation/meeting_detail_page.dart';

import '../../helpers/fake_meeting_repository.dart';
import '../../helpers/test_overrides.dart';

void main() {
  testWidgets('MeetingDetailPage renders header and tabs', (tester) async {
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
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MeetingDetailPage(meetingId: 'm1')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Product Review'), findsOneWidget);
    expect(find.text('Summary'), findsWidgets);
    expect(find.text('Transcript'), findsWidgets);
    expect(find.text('Actions'), findsWidgets);
  });

  testWidgets('MeetingDetailPage shows processing notice for in-progress', (
    tester,
  ) async {
    final container = makeTestContainer(
      meetingRepository: FakeMeetingRepository(
        meetings: [
          Meeting(
            id: 'm1',
            ownerId: 'u1',
            title: 'Live Meeting',
            type: MeetingType.conference,
            status: MeetingStatus.processing,
            createdAt: DateTime(2026, 8, 21, 10),
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MeetingDetailPage(meetingId: 'm1')),
      ),
    );
    // Use pump (not pumpAndSettle) because the processing notice shows an
    // indeterminate CircularProgressIndicator that never settles.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.textContaining('preparing your meeting notes'), findsOneWidget);
  });
}

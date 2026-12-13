import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';
import 'package:nimiteim/features/meetings/presentation/meeting_detail_page.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/memory/presentation/meeting_ask_box.dart';

void main() {
  testWidgets('a miss stays one honest line', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MeetingAskBox(meetings: [_meeting()])),
      ),
    );

    await tester.enterText(find.byType(TextField), 'glacier');
    await tester.tap(find.byTooltip('Search'));
    await tester.pump();

    expect(
      find.text('No matching lines in what you kept on this device.'),
      findsOneWidget,
    );
    expect(find.text('Ship the proposal on Friday'), findsNothing);
  });

  testWidgets('tapping a hit opens the meeting on that line', (tester) async {
    final meeting = _meeting();
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              Scaffold(body: MeetingAskBox(meetings: [meeting])),
        ),
        GoRoute(
          path: '/meetings/:id',
          builder: (context, state) => MeetingDetailPage(
            meetingId: state.pathParameters['id']!,
            segmentId: state.uri.queryParameters['line'],
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          meetingSeedProvider.overrideWithValue([meeting]),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );

    await tester.enterText(find.byType(TextField), 'proposal Friday');
    await tester.tap(find.byTooltip('Search'));
    await tester.pump();
    expect(find.text('Ada · Client call · 02:05'), findsOneWidget);

    await tester.tap(find.text('Ship the proposal on Friday'));
    await tester.pumpAndSettle();

    final quote = find.text('Ship the proposal on Friday');
    expect(quote, findsOneWidget);
    final viewHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final quoteRect = tester.getRect(quote);
    expect(quoteRect.top, greaterThanOrEqualTo(0));
    expect(quoteRect.bottom, lessThanOrEqualTo(viewHeight));

    final first = tester.getRect(find.text('Filler line 0 about nothing'));
    expect(first.bottom, lessThan(0));
  });
}

CapturedMeeting _meeting() {
  return CapturedMeeting(
    id: 'local-1',
    title: 'Client call',
    template: NoteTemplate.client,
    capturedAt: DateTime.utc(2026, 4, 2, 9),
    duration: const Duration(minutes: 20),
    notes: const MeetingNotes(
      id: 'local-1-notes',
      meetingId: 'local-1',
      summary: 'A client call',
    ),
    transcript: [
      for (var i = 0; i < 24; i++)
        TranscriptSegment(
          id: 'filler-$i',
          meetingId: 'local-1',
          speakerLabel: 'Speaker',
          text: 'Filler line $i about nothing',
          startMs: i * 1000,
        ),
      const TranscriptSegment(
        id: 'target',
        meetingId: 'local-1',
        speakerLabel: 'Ada',
        text: 'Ship the proposal on Friday',
        startMs: 125000,
      ),
    ],
  );
}

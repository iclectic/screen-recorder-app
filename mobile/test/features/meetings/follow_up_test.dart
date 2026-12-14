import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/follow_up.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/features/meetings/presentation/meeting_detail_page.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/memory/presentation/follow_up_panel.dart';

import '../../helpers/test_overrides.dart';

void main() {
  final meeting = CapturedMeeting(
    id: 'm1',
    title: 'Design review',
    template: NoteTemplate.general,
    capturedAt: DateTime(2026, 12, 14, 15),
    duration: const Duration(minutes: 20),
    notes: const MeetingNotes(
      id: 'm1-notes',
      meetingId: 'm1',
      summary: 'We kept the pilot price.',
      keyDecisions: ['Price stays at the pilot rate'],
    ),
    actions: const [
      ActionItem(id: 'a1', meetingId: 'm1', description: 'Send the deck'),
    ],
  );

  testWidgets('the meeting and its Ask box can draft a follow-up', (
    tester,
  ) async {
    final container = makeTestContainer(
      extraOverrides: [
        meetingSeedProvider.overrideWithValue([meeting]),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MeetingDetailPage(meetingId: 'm1')),
      ),
    );
    await tester.pump();

    expect(find.text('Draft follow-up'), findsOneWidget);
    expect(find.text('Draft a follow-up'), findsOneWidget);
  });

  testWidgets('the draft is editable and copy does not leave the device', (
    tester,
  ) async {
    final clipboard = _MemoryClipboard();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FollowUpPanel(meeting: meeting, clipboard: clipboard),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Draft follow-up'));
    await tester.pump();

    expect(
      find.textContaining('Decision · Price stays at the pilot rate'),
      findsOneWidget,
    );
    expect(find.textContaining('Action · Send the deck'), findsOneWidget);

    final field = tester.widget<TextField>(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == 'Follow-up',
      ),
    );
    field.controller!.text = 'Edited follow-up for the deck';
    await tester.ensureVisible(find.text('Copy'));
    await tester.tap(find.text('Copy'));
    await tester.pump();

    expect(clipboard.text, 'Edited follow-up for the deck');
    expect(clipboard.writes, 1);
    expect(find.text('Copied'), findsOneWidget);
  });
}

class _MemoryClipboard implements TextClipboard {
  String text = '';
  int writes = 0;

  @override
  Future<void> write(String text) async {
    this.text = text;
    writes += 1;
  }
}

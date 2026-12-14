import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/features/meetings/data/note_share.dart';
import 'package:nimiteim/features/meetings/presentation/meeting_detail_page.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';

import '../../helpers/test_overrides.dart';

void main() {
  testWidgets('Export note shares the Markdown and not the audio path', (
    tester,
  ) async {
    const audioPath = '/recordings/secret-launch.m4a';
    final share = _RecordingShare();
    final meeting = CapturedMeeting(
      id: 'm1',
      title: 'Design review',
      template: NoteTemplate.general,
      capturedAt: DateTime(2026, 12, 14, 15),
      duration: const Duration(minutes: 20),
      audioPath: audioPath,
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
    final container = makeTestContainer(
      extraOverrides: [
        meetingSeedProvider.overrideWithValue([meeting]),
        noteShareProvider.overrideWithValue(share),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MeetingDetailPage(meetingId: 'm1')),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Export note'));
    await tester.pump();

    expect(share.markdown, contains('Price stays at the pilot rate'));
    expect(share.markdown, contains('Send the deck'));
    expect(share.markdown!.contains(audioPath), isFalse);
    expect(share.title, 'Design review');
  });
}

class _RecordingShare implements NoteShare {
  String? markdown;
  String? title;

  @override
  Future<void> share(String markdown, {required String title}) async {
    this.markdown = markdown;
    this.title = title;
  }
}

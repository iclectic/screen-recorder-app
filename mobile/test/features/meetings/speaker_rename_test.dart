import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/intelligence/speaker_names.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';
import 'package:nimiteim/features/meetings/data/local_clip_player.dart';
import 'package:nimiteim/features/meetings/presentation/meeting_detail_page.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';

import '../../helpers/test_overrides.dart';

void main() {
  testWidgets('renaming Speaker 2 updates every line with that id', (
    tester,
  ) async {
    final player = _RecordingPlayer();
    final meeting = CapturedMeeting(
      id: 'm1',
      title: 'Design review',
      template: NoteTemplate.general,
      capturedAt: DateTime(2026, 12, 14, 15),
      duration: const Duration(minutes: 8),
      audioPath: '/recordings/m1.m4a',
      notes: const MeetingNotes(id: 'm1-notes', meetingId: 'm1'),
      transcript: const [
        TranscriptSegment(
          id: 'a',
          meetingId: 'm1',
          speakerId: 'spk-2',
          speakerLabel: 'Speaker 2',
          text: 'Send the deck.',
          startMs: 1000,
          endMs: 3000,
        ),
        TranscriptSegment(
          id: 'b',
          meetingId: 'm1',
          speakerId: 'spk-1',
          speakerLabel: 'Speaker 1',
          text: 'I will review it.',
          startMs: 4000,
          endMs: 6000,
        ),
        TranscriptSegment(
          id: 'c',
          meetingId: 'm1',
          speakerId: 'spk-2',
          speakerLabel: 'Speaker 2',
          text: 'Friday is the date.',
          startMs: 7000,
          endMs: 9000,
        ),
      ],
    );
    final container = makeTestContainer(
      extraOverrides: [
        meetingSeedProvider.overrideWithValue([meeting]),
        localClipPlayerProvider.overrideWithValue(player),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: MeetingDetailPage(meetingId: 'm1')),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Transcript'));
    await tester.pumpAndSettle();

    expect(find.text('Speaker 2'), findsWidgets);
    await tester.tap(find.text('Rename Speaker 2'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      ),
      'Chioma',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Speaker 2'), findsNothing);
    expect(find.text('Chioma'), findsOneWidget);
    expect(find.textContaining('Chioma ·'), findsNWidgets(2));
    expect(find.textContaining('Speaker 1'), findsWidgets);
    expect(find.text('Friday is the date.'), findsOneWidget);

    await tester.tap(find.text('Play').first);
    await tester.pumpAndSettle();
    expect(player.played?.audioPath, '/recordings/m1.m4a');
    expect(player.uploads, 0);
  });
}

class _RecordingPlayer implements LocalClipPlayer {
  SpeakerClip? played;
  int uploads = 0;

  @override
  Future<void> play(SpeakerClip clip) async {
    played = clip;
  }
}

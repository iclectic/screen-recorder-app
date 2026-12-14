import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/intelligence/replay.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';
import 'package:nimiteim/features/meetings/data/meeting_replay.dart';
import 'package:nimiteim/features/meetings/presentation/meeting_detail_page.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';

import '../../helpers/test_overrides.dart';

void main() {
  testWidgets('opening an Ask hit seeks the local recording', (tester) async {
    final player = _RecordingReplay();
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
          id: 'line-1',
          meetingId: 'm1',
          speakerLabel: 'Speaker',
          text: 'Ship the proposal on Friday.',
          startMs: 90000,
        ),
      ],
    );
    final container = makeTestContainer(
      extraOverrides: [
        meetingSeedProvider.overrideWithValue([meeting]),
        meetingReplayProvider.overrideWithValue(player),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: MeetingDetailPage(meetingId: 'm1', segmentId: 'line-1'),
        ),
      ),
    );
    await tester.pump();

    expect(player.cue?.audioPath, '/recordings/m1.m4a');
    expect(player.cue?.startMs, 90000);
    expect(player.cue?.audioPath.startsWith('http'), isFalse);
  });
}

class _RecordingReplay implements MeetingReplay {
  ReplayCue? cue;

  @override
  Future<void> playFrom(ReplayCue cue) async {
    this.cue = cue;
  }
}

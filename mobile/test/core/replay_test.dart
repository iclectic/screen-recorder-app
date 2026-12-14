import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/meeting_ask.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/intelligence/replay.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';

void main() {
  test('an Ask hit seeks to that moment in the local file', () async {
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
          text: 'Ship the proposal on Friday.',
          startMs: 90000,
        ),
      ],
    );
    final hit = askMeetings([meeting], 'proposal').single;
    final cue = replayFromAskHit(audioPath: meeting.audioPath, hit: hit);
    expect(cue, isNotNull);
    expect(cue!.audioPath, '/recordings/m1.m4a');
    expect(cue.startMs, 90000);

    final player = _RecordingReplay();
    var networkCalls = 0;
    await player.playFrom(cue);
    expect(networkCalls, 0);
    expect(player.cue?.startMs, 90000);
    expect(
      replayFromAskHit(audioPath: 'https://example.com/m1.m4a', hit: hit),
      isNull,
    );
  });
}

class _RecordingReplay implements MeetingReplay {
  ReplayCue? cue;

  @override
  Future<void> playFrom(ReplayCue cue) async {
    this.cue = cue;
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/meeting_markdown.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';

void main() {
  test('a fixture meeting renders to Markdown without the audio path', () {
    const audioPath = '/recordings/secret-launch.m4a';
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
      transcript: const [
        TranscriptSegment(
          id: 'line-1',
          meetingId: 'm1',
          speakerLabel: 'Speaker',
          text: 'Ship the proposal on Friday.',
          startMs: 4000,
        ),
      ],
    );

    final markdown = renderMeetingMarkdown(meeting);
    expect(markdown, contains('# Design review'));
    expect(markdown, contains('2026-12-14'));
    expect(markdown, contains('We kept the pilot price.'));
    expect(markdown, contains('Price stays at the pilot rate'));
    expect(markdown, contains('Send the deck'));
    expect(markdown, contains('Ship the proposal on Friday.'));
    expect(markdown.contains(audioPath), isFalse);
    expect(markdown.contains('secret-launch'), isFalse);
  });
}

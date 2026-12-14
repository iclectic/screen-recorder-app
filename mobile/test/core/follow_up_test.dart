import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/follow_up.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/enums.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';

void main() {
  test('a fixture draft contains the decision and the open action', () async {
    final meeting = CapturedMeeting(
      id: 'm1',
      title: 'Design review',
      template: NoteTemplate.general,
      capturedAt: DateTime(2026, 12, 14, 15),
      duration: const Duration(minutes: 20),
      audioPath: '/recordings/m1.m4a',
      notes: const MeetingNotes(
        id: 'm1-notes',
        meetingId: 'm1',
        summary: 'We kept the pilot price.',
        keyDecisions: ['Price stays at the pilot rate'],
      ),
      actions: const [
        ActionItem(id: 'a1', meetingId: 'm1', description: 'Send the deck'),
        ActionItem(
          id: 'a2',
          meetingId: 'm1',
          description: 'Already sent',
          status: ActionItemStatus.completed,
        ),
      ],
      transcript: const [
        TranscriptSegment(
          id: 's1',
          meetingId: 'm1',
          text: 'Please send the deck on Friday.',
        ),
      ],
    );

    final draft = draftFollowUp(meeting);
    expect(draft.text, contains('Price stays at the pilot rate'));
    expect(draft.text, contains('Send the deck'));
    expect(draft.text, contains('Please send the deck on Friday.'));
    expect(draft.quotes.map((quote) => quote.text), contains('Send the deck'));
    expect(
      draft.quotes.map((quote) => quote.text),
      contains('Price stays at the pilot rate'),
    );

    final clipboard = _MemoryClipboard();
    var networkCalls = 0;
    await copyFollowUp(draft.text, clipboard, network: () => networkCalls++);
    expect(networkCalls, 0);
    expect(clipboard.text, contains('Send the deck'));
    expect(clipboard.text, contains('Price stays at the pilot rate'));
  });
}

class _MemoryClipboard implements TextClipboard {
  String text = '';

  @override
  Future<void> write(String text) async {
    this.text = text;
  }
}

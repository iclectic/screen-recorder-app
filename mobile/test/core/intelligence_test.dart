import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/meeting_ask.dart';
import 'package:nimiteim/core/intelligence/meeting_brief.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/enums.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';

void main() {
  CapturedMeeting meeting({
    required String id,
    required DateTime at,
    List<ActionItem> actions = const [],
    List<String> decisions = const [],
    String? summary,
    List<TranscriptSegment> transcript = const [],
    String title = 'Weekly',
  }) {
    return CapturedMeeting(
      id: id,
      title: title,
      template: NoteTemplate.client,
      capturedAt: at,
      duration: const Duration(minutes: 12),
      notes: MeetingNotes(
        id: '$id-notes',
        meetingId: id,
        summary: summary,
        keyDecisions: decisions,
      ),
      actions: actions,
      transcript: transcript,
    );
  }

  test('brief lists open actions from the newest meeting first', () {
    final brief = buildMeetingBrief([
      meeting(
        id: 'older',
        at: DateTime(2026, 1, 1),
        actions: [
          const ActionItem(
            id: 'a1',
            meetingId: 'older',
            description: 'Send the older recap',
          ),
        ],
        decisions: ['Keep the Tuesday slot'],
      ),
      meeting(
        id: 'newer',
        at: DateTime(2026, 2, 1),
        actions: [
          const ActionItem(
            id: 'a2',
            meetingId: 'newer',
            description: 'Ship the proposal',
          ),
          const ActionItem(
            id: 'a3',
            meetingId: 'newer',
            description: 'Already done',
            status: ActionItemStatus.completed,
          ),
        ],
        decisions: ['Price stays at the pilot rate'],
      ),
    ]);

    expect(brief.openActions.map((line) => line.text), [
      'Ship the proposal',
      'Send the older recap',
    ]);
    expect(brief.openActions.first.meetingId, 'newer');
    expect(
      brief.openActions.map((line) => line.text),
      isNot(contains('Already done')),
    );
    expect(brief.recentDecisions.first.text, 'Price stays at the pilot rate');
    expect(brief.recentDecisions.first.meetingTitle, 'Weekly');
  });

  test('ask quotes the speaker line and ignores empty questions', () {
    final meetings = [
      meeting(
        id: 'm1',
        title: 'Client call',
        at: DateTime(2026, 3, 1),
        summary: 'The client wants a Friday launch.',
        decisions: ['Launch on Friday'],
        transcript: [
          const TranscriptSegment(
            id: 's1',
            meetingId: 'm1',
            speakerLabel: 'Ada',
            text: 'We should ship the proposal on Friday.',
            startMs: 90000,
          ),
        ],
      ),
    ];

    expect(askMeetings(meetings, 'what was said'), isEmpty);

    final hits = askMeetings(meetings, 'Friday proposal');
    expect(hits, isNotEmpty);
    expect(hits.first.source, 'Ada');
    expect(hits.first.quote, contains('proposal'));
    expect(hits.first.meetingId, 'm1');
    expect(hits.first.meetingTitle, 'Client call');
    expect(hits.first.startMs, 90000);
    expect(hits.first.formattedStart, '01:30');
    expect(hits.first.segmentId, 's1');
  });

  test('ask can find a decision when there is no transcript', () {
    final hits = askMeetings([
      meeting(
        id: 'm1',
        at: DateTime(2026, 3, 2),
        decisions: ['Keep the pilot price'],
      ),
    ], 'pilot price');

    expect(hits.single.source, 'Decision');
    expect(hits.single.quote, 'Keep the pilot price');
    expect(hits.single.startMs, isNull);
    expect(
      askMeetings([
        meeting(
          id: 'm1',
          at: DateTime(2026, 3, 2),
          decisions: ['Keep the pilot price'],
        ),
      ], 'unrelated glacier'),
      isEmpty,
    );
  });
}

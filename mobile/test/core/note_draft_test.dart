import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/meeting_ask.dart';
import 'package:nimiteim/core/intelligence/meeting_brief.dart';
import 'package:nimiteim/core/intelligence/note_draft.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';

void main() {
  const drafter = OnDeviceNoteDrafter();

  test('each shape fills the fields it names', () async {
    final cases = <NoteTemplate, List<String>>{
      NoteTemplate.standup: const [
        'Ada: What moved: the login fix shipped',
        'What is blocked: the design review',
        'Who is next: Ben sends the notes',
      ],
      NoteTemplate.client: const [
        'What they asked: a revised scope',
        'What you promised: the draft on Friday',
        'When you follow up: Tuesday',
      ],
      NoteTemplate.interview: const [
        'The role: product engineer',
        'The signal: they care about the user',
        'The decision still open: whether to move forward',
      ],
      NoteTemplate.oneOnOne: const [
        'What they needed: a clearer deadline',
        'What you agreed: Friday is the date',
        'The follow-up: send the notes',
      ],
      NoteTemplate.decisions: const [
        'The decision: ship the pilot',
        'The owner: Ada',
        'What happens if it slips: the launch moves a week',
      ],
      NoteTemplate.general: const [
        'Summary: We kept the pilot',
        'Point: Price was the open question',
        'Decision: Price stays at the pilot rate',
      ],
    };

    final expected = <NoteTemplate, Map<String, String>>{
      NoteTemplate.standup: const {
        'What moved': 'the login fix shipped',
        'What is blocked': 'the design review',
        'Who is next': 'Ben sends the notes',
      },
      NoteTemplate.client: const {
        'What they asked': 'a revised scope',
        'What you promised': 'the draft on Friday',
        'When you follow up': 'Tuesday',
      },
      NoteTemplate.interview: const {
        'The role': 'product engineer',
        'The signal': 'they care about the user',
        'The decision still open': 'whether to move forward',
      },
      NoteTemplate.oneOnOne: const {
        'What they needed': 'a clearer deadline',
        'What you agreed': 'Friday is the date',
        'The follow-up': 'send the notes',
      },
      NoteTemplate.decisions: const {
        'The decision': 'ship the pilot',
        'The owner': 'Ada',
        'What happens if it slips': 'the launch moves a week',
      },
      NoteTemplate.general: const {
        'Summary': 'We kept the pilot',
        'Points': 'Price was the open question',
        'Decisions': 'Price stays at the pilot rate',
      },
    };

    for (final template in NoteTemplate.values) {
      final draft = await drafter.draft(template, cases[template]!);
      expect(draft.template, template);
      expect(draft.notice, isNull);
      for (final field in fieldsFor(template)) {
        expect(
          draft.textFor(field.name),
          expected[template]![field.name],
          reason: field.name,
        );
      }
      final kept = keepFields(template, [
        for (final field in fieldsFor(template)) draft.textFor(field.name),
      ]);
      expect(kept.summary, isNotEmpty, reason: template.name);
    }
  });

  test('a line that does not name a field stays out of the note', () async {
    final draft = await drafter.draft(NoteTemplate.general, const [
      'We talked about the weather',
    ]);
    expect(draft.hasText, isFalse);
  });

  test('kept fields land where the brief and Ask already look', () async {
    final draft = await drafter.draft(NoteTemplate.standup, const [
      'What moved: the login fix shipped',
      'What is blocked: the design review',
      'Who is next: Ben sends the notes',
    ]);
    final kept = keepFields(NoteTemplate.standup, [
      for (final field in fieldsFor(NoteTemplate.standup))
        draft.textFor(field.name),
    ]);
    expect(kept.summary, 'the login fix shipped');
    expect(kept.actionsText, 'the design review\nBen sends the notes');

    final meeting = CapturedMeeting(
      id: 'local-1',
      title: 'Standup',
      template: NoteTemplate.standup,
      capturedAt: DateTime.utc(2026, 4, 2),
      duration: const Duration(minutes: 10),
      notes: MeetingNotes(
        id: 'local-1-notes',
        meetingId: 'local-1',
        summary: kept.summary,
        keyDecisions: const [],
        keyPoints: const [],
      ),
      actions: [
        for (final line in kept.actionsText.split('\n'))
          ActionItem(id: line, meetingId: 'local-1', description: line),
      ],
    );
    final brief = buildMeetingBrief([meeting]);
    expect(brief.openActions.map((line) => line.text), [
      'the design review',
      'Ben sends the notes',
    ]);
    expect(brief.openActions.first.meetingTitle, 'Standup');
    final hits = askMeetings([meeting], 'design review');
    expect(hits.single.quote, 'the design review');
  });

  test('an edited field replaces the draft when the note is kept', () {
    final kept = keepFields(NoteTemplate.general, const [
      'The pilot price changed',
      'Price was the open question',
      'Price stays at the pilot rate',
    ]);
    expect(kept.summary, 'The pilot price changed');
    expect(kept.pointsText, 'Price was the open question');
    expect(kept.decisionsText, 'Price stays at the pilot rate');
  });
}

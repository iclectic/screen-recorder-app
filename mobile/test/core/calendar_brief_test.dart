import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/calendar_brief.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/enums.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/features/calendar/application/calendar_controller.dart';
import 'package:nimiteim/features/calendar/data/calendar_account.dart';

void main() {
  final now = DateTime(2026, 12, 14, 14, 0);

  CapturedMeeting kept({
    required String title,
    String summary = '',
    List<String> decisions = const [],
    List<ActionItem> actions = const [],
  }) {
    return CapturedMeeting(
      id: title,
      title: title,
      template: NoteTemplate.client,
      capturedAt: DateTime(2026, 12, 1),
      duration: const Duration(minutes: 20),
      notes: MeetingNotes(
        id: '$title-notes',
        meetingId: title,
        summary: summary,
        keyDecisions: decisions,
      ),
      actions: actions,
    );
  }

  test('a matching event keeps open actions from that meeting', () async {
    final event = CalendarEvent(
      id: 'e1',
      title: 'Design review',
      startsAt: DateTime(2026, 12, 14, 15, 0),
    );
    final meetings = [
      kept(
        title: 'Design review',
        actions: const [
          ActionItem(
            id: 'a1',
            meetingId: 'Design review',
            description: 'Send the deck',
          ),
          ActionItem(
            id: 'a2',
            meetingId: 'Design review',
            description: 'Already sent',
            status: ActionItemStatus.completed,
          ),
        ],
        decisions: const ['Ship the pilot'],
      ),
      kept(
        title: 'Groceries',
        actions: const [
          ActionItem(
            id: 'a3',
            meetingId: 'Groceries',
            description: 'Buy oat milk',
          ),
        ],
      ),
    ];

    final brief = briefForEvent(event, meetings);
    expect(brief.hasMatch, isTrue);
    expect(brief.lines.openActions.map((line) => line.text), ['Send the deck']);
    expect(brief.lines.openActions.single.meetingTitle, 'Design review');
    expect(brief.lines.recentDecisions.single.text, 'Ship the pilot');
    expect(
      brief.lines.openActions.map((line) => line.text),
      isNot(contains('Already sent')),
    );
    expect(
      brief.lines.openActions.map((line) => line.text),
      isNot(contains('Buy oat milk')),
    );

    final account = _FakeCalendar(events: [event]);
    final controller = CalendarController(account, clock: () => now);
    expect(account.reads, 0);
    await controller.turnOn(meetings);
    expect(controller.state.nextEvent?.title, 'Design review');
    expect(account.reads, 1);
  });

  test('a miss does not invent lines, and an attendee can match a note', () {
    final miss = briefForEvent(
      CalendarEvent(
        id: 'e2',
        title: 'Board prep',
        startsAt: DateTime(2026, 12, 14, 16, 0),
      ),
      [
        kept(
          title: 'Groceries',
          actions: const [
            ActionItem(
              id: 'a3',
              meetingId: 'Groceries',
              description: 'Buy oat milk',
            ),
          ],
        ),
      ],
    );
    expect(miss.hasMatch, isFalse);
    expect(miss.lines.isEmpty, isTrue);

    final byName = briefForEvent(
      CalendarEvent(
        id: 'e3',
        title: 'Intro',
        startsAt: DateTime(2026, 12, 14, 16, 30),
        attendees: const ['Priya Shah <priya@example.com>'],
      ),
      [kept(title: 'Catch up', summary: 'Priya asked for the deck')],
    );
    expect(byName.hasMatch, isTrue);
    expect(byName.matches.single.title, 'Catch up');
  });

  test('a denied calendar removes the event and leaves the notes', () async {
    final meetings = [kept(title: 'Design review')];
    final controller = CalendarController(
      _FakeCalendar(denied: true),
      clock: () => now,
    );
    await controller.turnOn(meetings);
    expect(controller.state.gate, CalendarGate.denied);
    expect(controller.state.nextEvent, isNull);
    expect(controller.state.reminder, isNull);
    expect(meetings.single.title, 'Design review');

    const unconnected = GoogleCalendarAccount();
    expect(await unconnected.permission(), CalendarPermission.denied);
    expect(await unconnected.upcoming(now), isEmpty);
  });

  test('the reminder is due at the lead time with no network', () {
    final event = CalendarEvent(
      id: 'e1',
      title: 'Design review',
      startsAt: DateTime(2026, 12, 14, 15, 0),
    );
    final reminder = planReminder(event, const Duration(minutes: 15));
    expect(reminder.fireAt, DateTime(2026, 12, 14, 14, 45));
    expect(reminderIsDue(reminder, DateTime(2026, 12, 14, 14, 44)), isFalse);
    expect(reminderIsDue(reminder, DateTime(2026, 12, 14, 14, 45)), isTrue);
    expect(reminderIsDue(reminder, event.startsAt), isFalse);

    final controller = CalendarController(
      _FakeCalendar(events: [event]),
      clock: () => now,
    );
    controller.chooseLead(const Duration(hours: 1));
    expect(controller.state.reminder, isNull);
  });

  test(
    'choosing a lead reschedules the reminder already on the device',
    () async {
      final event = CalendarEvent(
        id: 'e1',
        title: 'Design review',
        startsAt: DateTime(2026, 12, 14, 15, 0),
      );
      final account = _FakeCalendar(events: [event]);
      final controller = CalendarController(account, clock: () => now);
      await controller.turnOn(const []);
      expect(controller.state.reminder?.fireAt, DateTime(2026, 12, 14, 14, 45));
      controller.chooseLead(const Duration(hours: 1));
      expect(controller.state.reminder?.fireAt, DateTime(2026, 12, 14, 14, 0));
      expect(account.reads, 1);
      controller.revoke();
      expect(controller.state.nextEvent, isNull);
      expect(controller.state.reminder, isNull);
    },
  );
}

class _FakeCalendar implements CalendarAccount {
  _FakeCalendar({this.events = const [], this.denied = false});

  final List<CalendarEvent> events;
  final bool denied;
  var reads = 0;

  @override
  Future<CalendarPermission> permission() async {
    reads += 1;
    return denied ? CalendarPermission.denied : CalendarPermission.granted;
  }

  @override
  Future<List<CalendarEvent>> upcoming(DateTime now) async => events;
}

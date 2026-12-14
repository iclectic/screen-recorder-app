import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/calendar_brief.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/action_item.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/features/calendar/application/calendar_controller.dart';
import 'package:nimiteim/features/calendar/data/calendar_account.dart';
import 'package:nimiteim/features/home/presentation/home_page.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';

import '../../helpers/test_overrides.dart';

void main() {
  final now = DateTime(2026, 12, 14, 14, 50);

  CapturedMeeting kept(String title, String action) {
    return CapturedMeeting(
      id: title,
      title: title,
      template: NoteTemplate.general,
      capturedAt: DateTime(2026, 12, 1),
      duration: const Duration(minutes: 10),
      notes: MeetingNotes(id: '$title-notes', meetingId: title),
      actions: [
        ActionItem(id: '$title-action', meetingId: title, description: action),
      ],
    );
  }

  Future<void> pumpHome(
    WidgetTester tester, {
    required CalendarAccount account,
    required List<CapturedMeeting> meetings,
  }) async {
    final container = makeTestContainer(
      extraOverrides: [
        calendarAccountProvider.overrideWithValue(account),
        calendarClockProvider.overrideWithValue(() => now),
        meetingSeedProvider.overrideWithValue(meetings),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: HomePage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Home does not read the calendar until it is turned on', (
    tester,
  ) async {
    final account = _CountingCalendar(
      events: [
        CalendarEvent(
          id: 'e1',
          title: 'Design review',
          startsAt: DateTime(2026, 12, 14, 15),
        ),
      ],
    );
    await pumpHome(tester, account: account, meetings: const []);
    expect(account.reads, 0);
    expect(find.text('Next'), findsNothing);
    expect(
      find.widgetWithText(OutlinedButton, 'Record Conversation'),
      findsOneWidget,
    );
  });

  testWidgets('a matching event shows its open action and Record stays', (
    tester,
  ) async {
    await pumpHome(
      tester,
      account: _CountingCalendar(
        events: [
          CalendarEvent(
            id: 'e1',
            title: 'Design review',
            startsAt: DateTime(2026, 12, 14, 15),
          ),
        ],
      ),
      meetings: [
        kept('Design review', 'Send the deck'),
        kept('Groceries', 'Buy oat milk'),
      ],
    );

    await tester.tap(find.text('Use Google Calendar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Design review'), findsWidgets);
    expect(find.textContaining('Send the deck'), findsOneWidget);
    expect(find.text('Buy oat milk'), findsNothing);
    expect(find.text('Design review is coming up.'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Record Conversation'),
      findsOneWidget,
    );
  });

  testWidgets('a miss shows the event title and Record without other notes', (
    tester,
  ) async {
    await pumpHome(
      tester,
      account: _CountingCalendar(
        events: [
          CalendarEvent(
            id: 'e1',
            title: 'Board prep',
            startsAt: DateTime(2026, 12, 14, 16),
          ),
        ],
      ),
      meetings: [kept('Groceries', 'Buy oat milk')],
    );

    await tester.tap(find.text('Use Google Calendar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Board prep'), findsOneWidget);
    expect(find.text('Buy oat milk'), findsNothing);
    expect(find.text('Groceries'), findsOneWidget);
    expect(
      find.widgetWithText(OutlinedButton, 'Record Conversation'),
      findsWidgets,
    );
  });

  testWidgets('a denied calendar leaves today Home and Record', (tester) async {
    await pumpHome(
      tester,
      account: _CountingCalendar(denied: true),
      meetings: [kept('Design review', 'Send the deck')],
    );

    await tester.tap(find.text('Use Google Calendar'));
    await tester.pumpAndSettle();

    expect(find.text('Next'), findsNothing);
    expect(find.textContaining('Send the deck'), findsOneWidget);
    expect(find.textContaining('error'), findsNothing);
    expect(find.textContaining('denied'), findsNothing);
    expect(
      find.widgetWithText(OutlinedButton, 'Record Conversation'),
      findsOneWidget,
    );
  });
}

class _CountingCalendar implements CalendarAccount {
  _CountingCalendar({this.events = const [], this.denied = false});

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

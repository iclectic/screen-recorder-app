import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/calendar_brief.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/consent_note.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';
import 'package:nimiteim/features/calendar/application/calendar_controller.dart';
import 'package:nimiteim/features/calendar/data/calendar_account.dart';
import 'package:nimiteim/features/home/presentation/home_page.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';

import '../../helpers/test_overrides.dart';

void main() {
  const transcript = 'The secret launch date is the 19th.';
  const audioPath = '/recordings/secret-launch.m4a';
  final now = DateTime(2026, 12, 14, 14, 50);

  testWidgets('Email a consent note is off until it is turned on', (
    tester,
  ) async {
    final mailer = _RecordingMailer();
    await _pump(
      tester,
      mailer: mailer,
      now: now,
      event: CalendarEvent(
        id: 'e1',
        title: 'Design review',
        startsAt: DateTime(2026, 12, 14, 15),
        attendees: const ['Priya Shah <priya@example.com>'],
      ),
    );

    await tester.tap(find.text('Use Google Calendar'));
    await tester.pumpAndSettle();

    final toggle = tester.widget<Switch>(find.byType(Switch));
    expect(toggle.value, isFalse);
    expect(find.text('Send'), findsNothing);
    expect(find.textContaining(transcript), findsNothing);
    expect(find.textContaining(audioPath), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(find.textContaining('on my device'), findsOneWidget);
    expect(
      find.textContaining('Priya Shah <priya@example.com>'),
      findsOneWidget,
    );
    expect(find.textContaining(transcript), findsNothing);
    expect(find.textContaining(audioPath), findsNothing);

    await tester.ensureVisible(find.text('Send'));
    await tester.tap(find.text('Send'));
    await tester.pump();

    expect(mailer.note, isNotNull);
    expect(mailer.note!.body.contains(transcript), isFalse);
    expect(mailer.note!.body.contains(audioPath), isFalse);
    expect(mailer.networkCalls, 0);
    expect(find.textContaining('Priya Shah'), findsWidgets);
  });

  testWidgets('an event without attendees does not offer the note', (
    tester,
  ) async {
    await _pump(
      tester,
      mailer: _RecordingMailer(),
      now: now,
      event: CalendarEvent(
        id: 'e1',
        title: 'Design review',
        startsAt: DateTime(2026, 12, 14, 15),
      ),
    );
    await tester.tap(find.text('Use Google Calendar'));
    await tester.pumpAndSettle();
    expect(find.text('Email a consent note'), findsNothing);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required ConsentMailer mailer,
  required DateTime now,
  required CalendarEvent event,
}) {
  final meeting = CapturedMeeting(
    id: 'm1',
    title: 'Design review',
    template: NoteTemplate.general,
    capturedAt: DateTime(2026, 12, 1),
    duration: const Duration(minutes: 10),
    audioPath: '/recordings/secret-launch.m4a',
    notes: const MeetingNotes(id: 'm1-notes', meetingId: 'm1'),
    transcript: const [
      TranscriptSegment(
        id: 's1',
        meetingId: 'm1',
        text: 'The secret launch date is the 19th.',
      ),
    ],
  );
  final container = makeTestContainer(
    extraOverrides: [
      calendarAccountProvider.overrideWithValue(_Calendar(events: [event])),
      calendarClockProvider.overrideWithValue(() => now),
      meetingSeedProvider.overrideWithValue([meeting]),
      consentMailerProvider.overrideWithValue(mailer),
    ],
  );
  return tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const MaterialApp(home: HomePage()),
    ),
  );
}

class _Calendar implements CalendarAccount {
  _Calendar({required this.events});

  final List<CalendarEvent> events;

  @override
  Future<CalendarPermission> permission() async => CalendarPermission.granted;

  @override
  Future<List<CalendarEvent>> upcoming(DateTime now) async => events;
}

class _RecordingMailer implements ConsentMailer {
  ConsentNote? note;
  int networkCalls = 0;

  @override
  Future<ConsentDelivery> send(ConsentNote note) async {
    this.note = note;
    return ConsentDelivery(
      sent: false,
      notice:
          'This build does not send mail yet. The note is ready for ${note.recipients.join(', ')}.',
    );
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/calendar_brief.dart';
import 'package:nimiteim/core/intelligence/consent_note.dart';
import 'package:nimiteim/features/calendar/application/calendar_controller.dart';

void main() {
  const transcript = 'The secret launch date is the 19th.';
  const audioPath = '/recordings/secret-launch.m4a';

  test('the consent note names the recording and leaves out the audio', () {
    final note = consentNoteFor(
      CalendarEvent(
        id: 'e1',
        title: 'Design review',
        startsAt: DateTime(2026, 12, 14, 15),
        attendees: const ['Priya Shah <priya@example.com>'],
      ),
    );

    expect(note, isNotNull);
    expect(note!.body, contains('on my device'));
    expect(note.body, contains('Design review'));
    expect(note.body.contains(transcript), isFalse);
    expect(note.body.contains(audioPath), isFalse);
    expect(note.subject.contains(transcript), isFalse);
    expect(note.recipients, ['Priya Shah <priya@example.com>']);
    expect(
      consentNoteFor(
        CalendarEvent(
          id: 'e2',
          title: 'Solo',
          startsAt: DateTime(2026, 12, 14, 15),
        ),
      ),
      isNull,
    );
  });

  test('the offer is off and only open in the 24 hours before', () {
    expect(const CalendarState().consentEmail, isFalse);
    final soon = CalendarEvent(
      id: 'e1',
      title: 'Design review',
      startsAt: DateTime(2026, 12, 14, 15),
      attendees: const ['Priya'],
    );
    final later = CalendarEvent(
      id: 'e2',
      title: 'Next week',
      startsAt: DateTime(2026, 12, 16, 15),
      attendees: const ['Priya'],
    );
    final now = DateTime(2026, 12, 14, 14, 50);
    expect(consentOfferOpen(soon, now), isTrue);
    expect(consentOfferOpen(later, now), isFalse);
  });
}

import 'meeting_brief.dart';
import 'captured_meeting.dart';

/// One event from a calendar the person turned on.
class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    this.attendees = const [],
  });

  final String id;
  final String title;
  final DateTime startsAt;

  /// Display names or email addresses, when the calendar has them.
  final List<String> attendees;
}

/// The reminder stored on the device. Scheduling it does not use the network.
class PlannedReminder {
  const PlannedReminder({
    required this.eventId,
    required this.eventTitle,
    required this.startsAt,
    required this.fireAt,
    required this.lead,
  });

  final String eventId;
  final String eventTitle;
  final DateTime startsAt;
  final DateTime fireAt;
  final Duration lead;
}

/// What Home can say about the next event, drawn only from notes that match.
class EventBrief {
  const EventBrief({
    required this.event,
    required this.matches,
    required this.lines,
  });

  final CalendarEvent event;
  final List<CapturedMeeting> matches;
  final MeetingBrief lines;

  bool get hasMatch => matches.isNotEmpty;
}

const _titleStopWords = {
  'the',
  'and',
  'for',
  'with',
  'from',
  'this',
  'that',
  'meeting',
  'call',
  'sync',
  'weekly',
  'today',
};

/// The soonest event that has not started yet.
CalendarEvent? nextCalendarEvent(List<CalendarEvent> events, DateTime now) {
  final upcoming =
      events.where((event) => !event.startsAt.isBefore(now)).toList()
        ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  if (upcoming.isEmpty) return null;
  return upcoming.first;
}

/// Notes that share a title word with [event], or name one of its attendees.
List<CapturedMeeting> meetingsForEvent(
  CalendarEvent event,
  List<CapturedMeeting> meetings,
) {
  return [
    for (final meeting in meetings)
      if (_titleMatches(event.title, meeting.title) ||
          _attendeeMatches(event, meeting))
        meeting,
  ];
}

EventBrief briefForEvent(CalendarEvent event, List<CapturedMeeting> meetings) {
  final matches = meetingsForEvent(event, meetings);
  return EventBrief(
    event: event,
    matches: matches,
    lines: buildMeetingBrief(matches),
  );
}

PlannedReminder planReminder(CalendarEvent event, Duration lead) {
  return PlannedReminder(
    eventId: event.id,
    eventTitle: event.title,
    startsAt: event.startsAt,
    fireAt: event.startsAt.subtract(lead),
    lead: lead,
  );
}

/// True from the lead time until the event starts. The clock is local.
bool reminderIsDue(PlannedReminder reminder, DateTime now) {
  return !now.isBefore(reminder.fireAt) && now.isBefore(reminder.startsAt);
}

bool _titleMatches(String eventTitle, String meetingTitle) {
  final eventWords = _words(eventTitle);
  final meetingWords = _words(meetingTitle);
  if (eventWords.isEmpty || meetingWords.isEmpty) return false;
  for (final word in eventWords) {
    if (meetingWords.contains(word)) return true;
  }
  return false;
}

bool _attendeeMatches(CalendarEvent event, CapturedMeeting meeting) {
  if (event.attendees.isEmpty) return false;
  final haystack = [
    meeting.title,
    meeting.notes.summary ?? '',
    ...meeting.notes.keyDecisions,
    ...meeting.notes.keyPoints,
    for (final action in meeting.actions) action.description,
  ].join('\n');
  for (final attendee in event.attendees) {
    for (final token in _attendeeTokens(attendee)) {
      if (_containsWord(haystack, token)) return true;
    }
  }
  return false;
}

Set<String> _words(String title) {
  return title
      .toLowerCase()
      .split(RegExp(r'[^a-z0-9]+'))
      .where((word) => word.length >= 4 && !_titleStopWords.contains(word))
      .toSet();
}

Iterable<String> _attendeeTokens(String raw) {
  final tokens = <String>{};
  final name = raw.split('<').first.split('@').first.trim().toLowerCase();
  for (final part in name.split(RegExp(r'[^a-z0-9]+'))) {
    if (part.length >= 3) tokens.add(part);
  }
  return tokens;
}

bool _containsWord(String haystack, String word) {
  return RegExp(
    '\\b${RegExp.escape(word)}\\b',
    caseSensitive: false,
  ).hasMatch(haystack);
}

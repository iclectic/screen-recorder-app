import '../models/enums.dart';
import 'captured_meeting.dart';

/// One open action or decision, named with the meeting it came from.
class BriefLine {
  const BriefLine({
    required this.meetingId,
    required this.meetingTitle,
    required this.text,
  });

  final String meetingId;
  final String meetingTitle;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is BriefLine &&
      other.meetingId == meetingId &&
      other.meetingTitle == meetingTitle &&
      other.text == text;

  @override
  int get hashCode => Object.hash(meetingId, meetingTitle, text);
}

/// What to walk in with, drawn only from meetings already kept on device.
class MeetingBrief {
  const MeetingBrief({
    this.openActions = const [],
    this.recentDecisions = const [],
  });

  final List<BriefLine> openActions;
  final List<BriefLine> recentDecisions;

  bool get isEmpty => openActions.isEmpty && recentDecisions.isEmpty;
}

/// Newest meetings first. Open actions beat completed ones. Caps keep the
/// home screen to a briefing, not a dump of every note.
MeetingBrief buildMeetingBrief(
  List<CapturedMeeting> meetings, {
  int maxActions = 5,
  int maxDecisions = 3,
}) {
  final sorted = [...meetings]
    ..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
  final actions = <BriefLine>[];
  final decisions = <BriefLine>[];
  for (final meeting in sorted) {
    for (final action in meeting.actions) {
      if (action.status != ActionItemStatus.open) continue;
      final text = action.description.trim();
      if (text.isEmpty || actions.length >= maxActions) continue;
      actions.add(
        BriefLine(
          meetingId: meeting.id,
          meetingTitle: meeting.title,
          text: text,
        ),
      );
    }
    for (final decision in meeting.notes.keyDecisions) {
      final text = decision.trim();
      if (text.isEmpty || decisions.length >= maxDecisions) continue;
      decisions.add(
        BriefLine(
          meetingId: meeting.id,
          meetingTitle: meeting.title,
          text: text,
        ),
      );
    }
  }
  return MeetingBrief(openActions: actions, recentDecisions: decisions);
}

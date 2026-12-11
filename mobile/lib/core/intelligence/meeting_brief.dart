import '../models/enums.dart';
import 'captured_meeting.dart';

/// What to walk in with, drawn only from meetings already kept on device.
class MeetingBrief {
  const MeetingBrief({
    this.openActions = const [],
    this.recentDecisions = const [],
  });

  final List<String> openActions;
  final List<String> recentDecisions;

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
  final actions = <String>[];
  final decisions = <String>[];
  for (final meeting in sorted) {
    for (final action in meeting.actions) {
      if (action.status != ActionItemStatus.open) continue;
      final text = action.description.trim();
      if (text.isEmpty || actions.length >= maxActions) continue;
      actions.add(text);
    }
    for (final decision in meeting.notes.keyDecisions) {
      final text = decision.trim();
      if (text.isEmpty || decisions.length >= maxDecisions) continue;
      decisions.add(text);
    }
  }
  return MeetingBrief(openActions: actions, recentDecisions: decisions);
}

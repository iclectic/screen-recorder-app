import '../models/enums.dart';
import 'captured_meeting.dart';

/// A line the draft was built from. The draft stays attached to these.
class FollowUpQuote {
  const FollowUpQuote({required this.source, required this.text});

  final String source;
  final String text;
}

/// An editable follow-up. Nothing here sends mail or posts to Slack.
class FollowUpDraft {
  const FollowUpDraft({required this.text, required this.quotes});

  final String text;
  final List<FollowUpQuote> quotes;
}

/// Writes text the person can paste. It has no network call.
abstract class TextClipboard {
  Future<void> write(String text);
}

/// Builds a follow-up from the kept note and the transcript.
FollowUpDraft draftFollowUp(CapturedMeeting meeting) {
  final decisions = meeting.notes.keyDecisions
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  final actions = meeting.actions
      .where((action) => action.status == ActionItemStatus.open)
      .map((action) => action.description.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  final lines = meeting.transcript
      .map((segment) => segment.text.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  final summary = meeting.notes.summary?.trim();

  final quotes = <FollowUpQuote>[
    if (summary != null && summary.isNotEmpty)
      FollowUpQuote(source: 'Summary', text: summary),
    for (final decision in decisions)
      FollowUpQuote(source: 'Decision', text: decision),
    for (final action in actions) FollowUpQuote(source: 'Action', text: action),
    for (final line in lines) FollowUpQuote(source: 'Transcript', text: line),
  ];

  final body = StringBuffer()
    ..writeln(meeting.title.trim().isEmpty ? 'Follow-up' : meeting.title.trim())
    ..writeln();
  if (summary != null && summary.isNotEmpty) {
    body
      ..writeln(summary)
      ..writeln();
  }
  body.writeln('Decisions');
  if (decisions.isEmpty) {
    body.writeln('None kept.');
  } else {
    for (final decision in decisions) {
      body.writeln('- $decision');
    }
  }
  body
    ..writeln()
    ..writeln('Open actions');
  if (actions.isEmpty) {
    body.writeln('None kept.');
  } else {
    for (final action in actions) {
      body.writeln('- $action');
    }
  }
  if (lines.isNotEmpty) {
    body
      ..writeln()
      ..writeln('From the transcript');
    for (final line in lines) {
      body.writeln('- $line');
    }
  }

  return FollowUpDraft(text: body.toString().trimRight(), quotes: quotes);
}

/// Puts [text] on [clipboard]. [network] is accepted so a test can prove it
/// is never called. Copy does not send mail or post to Slack.
Future<void> copyFollowUp(
  String text,
  TextClipboard clipboard, {
  void Function()? network,
}) {
  return clipboard.write(text);
}

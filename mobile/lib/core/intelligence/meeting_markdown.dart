import 'captured_meeting.dart';

/// The note as Markdown. The audio path is not part of the note.
String renderMeetingMarkdown(CapturedMeeting meeting) {
  final title = meeting.title.trim().isEmpty ? 'Meeting' : meeting.title.trim();
  final buffer = StringBuffer()
    ..writeln('# $title')
    ..writeln()
    ..writeln(_date(meeting.capturedAt))
    ..writeln()
    ..writeln('## Summary')
    ..writeln(_textOrNone(meeting.notes.summary))
    ..writeln()
    ..writeln('## Decisions');
  _bullets(
    buffer,
    meeting.notes.keyDecisions
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty),
  );
  buffer
    ..writeln()
    ..writeln('## Actions');
  _bullets(
    buffer,
    meeting.actions
        .map((action) => action.description.trim())
        .where((line) => line.isNotEmpty),
  );
  buffer
    ..writeln()
    ..writeln('## Transcript');
  final lines = meeting.transcript
      .map((segment) {
        final text = segment.text.trim();
        if (text.isEmpty) return '';
        final speaker = segment.speakerLabel?.trim() ?? '';
        final time = segment.formattedStart;
        final who = speaker.isEmpty ? 'Transcript' : speaker;
        return time.isEmpty ? '- $who: $text' : '- $who ($time): $text';
      })
      .where((line) => line.isNotEmpty);
  _bullets(buffer, lines, alreadyMarked: true);
  return buffer.toString();
}

void _bullets(
  StringBuffer buffer,
  Iterable<String> lines, {
  bool alreadyMarked = false,
}) {
  final list = lines.toList();
  if (list.isEmpty) {
    buffer.writeln('None kept.');
    return;
  }
  for (final line in list) {
    buffer.writeln(alreadyMarked ? line : '- $line');
  }
}

String _textOrNone(String? value) {
  final text = value?.trim() ?? '';
  return text.isEmpty ? 'None kept.' : text;
}

String _date(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

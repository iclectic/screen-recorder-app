import '../models/action_item.dart';
import '../models/meeting_notes.dart';
import '../models/transcript_segment.dart';
import 'note_template.dart';

/// A conversation kept on the device.
///
/// The audio file, notes, and transcript never leave the phone from this
/// object. Upload is a later, explicit step.
class CapturedMeeting {
  const CapturedMeeting({
    required this.id,
    required this.title,
    required this.template,
    required this.capturedAt,
    required this.duration,
    required this.notes,
    this.audioPath,
    this.transcript = const [],
    this.actions = const [],
    this.transcriptNotice,
  });

  final String id;
  final String title;
  final NoteTemplate template;
  final DateTime capturedAt;
  final Duration duration;
  final MeetingNotes notes;

  /// Absolute path of the audio file on this device, when one was recorded.
  final String? audioPath;
  final List<TranscriptSegment> transcript;
  final List<ActionItem> actions;

  /// Why the transcript is empty, when the on-device transcriber said so.
  final String? transcriptNotice;

  CapturedMeeting copyWith({
    List<TranscriptSegment>? transcript,
    String? transcriptNotice,
    bool clearTranscriptNotice = false,
  }) {
    return CapturedMeeting(
      id: id,
      title: title,
      template: template,
      capturedAt: capturedAt,
      duration: duration,
      notes: notes,
      audioPath: audioPath,
      transcript: transcript ?? this.transcript,
      actions: actions,
      transcriptNotice: clearTranscriptNotice
          ? null
          : (transcriptNotice ?? this.transcriptNotice),
    );
  }

  String get formattedDuration {
    if (duration.inSeconds < 60) return '${duration.inSeconds} sec';
    final minutes = duration.inMinutes;
    if (minutes < 60) return '$minutes min';
    final hours = minutes ~/ 60;
    final remaining = minutes % 60;
    return remaining == 0 ? '$hours h' : '$hours h $remaining min';
  }
}

import 'package:flutter/foundation.dart';

/// A single chronological segment of a meeting transcript.
///
/// Mirrors the `transcript_segments` table. Segments render chronologically
/// and support renaming the visible speaker label without rewriting the raw
/// transcript text.
@immutable
class TranscriptSegment {
  const TranscriptSegment({
    required this.id,
    required this.meetingId,
    required this.text,
    this.participantId,
    this.speakerId,
    this.speakerLabel,
    this.startMs,
    this.endMs,
    this.createdAt,
  });

  final String id;
  final String meetingId;
  final String? participantId;

  /// Stable id from this device. A display name is never guessed from the words.
  final String? speakerId;
  final String? speakerLabel;
  final int? startMs;
  final int? endMs;
  final String text;
  final DateTime? createdAt;

  factory TranscriptSegment.fromJson(Map<String, dynamic> json) {
    return TranscriptSegment(
      id: json['id'] as String,
      meetingId: (json['meeting_id'] as String?) ?? '',
      participantId: json['participant_id'] as String?,
      speakerId: json['speaker_id'] as String?,
      speakerLabel: json['speaker_label'] as String?,
      startMs: json['start_ms'] as int?,
      endMs: json['end_ms'] as int?,
      text: (json['text'] as String?) ?? '',
      createdAt: _parseDate(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'meeting_id': meetingId,
    'participant_id': participantId,
    'speaker_id': speakerId,
    'speaker_label': speakerLabel,
    'start_ms': startMs,
    'end_ms': endMs,
    'text': text,
    'created_at': createdAt?.toIso8601String(),
  };

  TranscriptSegment copyWith({
    String? speakerId,
    String? speakerLabel,
    String? text,
  }) {
    return TranscriptSegment(
      id: id,
      meetingId: meetingId,
      participantId: participantId,
      speakerId: speakerId ?? this.speakerId,
      speakerLabel: speakerLabel ?? this.speakerLabel,
      startMs: startMs,
      endMs: endMs,
      text: text ?? this.text,
      createdAt: createdAt,
    );
  }

  /// Formats the start offset as `MM:SS` or `HH:MM:SS`.
  String get formattedStart {
    final ms = startMs;
    if (ms == null || ms < 0) return '';
    final totalSeconds = ms ~/ 1000;
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    final mm = m.toString().padLeft(2, '0');
    final ss = s.toString().padLeft(2, '0');
    return h > 0 ? '$h:$mm:$ss' : '$mm:$ss';
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TranscriptSegment && id == other.id && text == other.text;

  @override
  int get hashCode => Object.hash(id, text);
}

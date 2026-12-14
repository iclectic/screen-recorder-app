import '../models/transcript_segment.dart';
import 'captured_meeting.dart';

/// Longest clip we play for one speaker. It is a range inside the file we kept.
const speakerClipMaxMs = 8000;

/// A speaker as they appear in one meeting.
class SpeakerGroup {
  const SpeakerGroup({
    required this.speakerKey,
    required this.label,
    required this.segments,
    required this.speakerId,
  });

  /// Id used to rename every line of this speaker in this meeting.
  final String speakerKey;

  /// Name on screen. "Speaker 2" until the person changes it.
  final String label;
  final List<TranscriptSegment> segments;

  /// Local id remembered across meetings. Null when this group has no stable id.
  final String? speakerId;
}

/// A short range inside an audio file that is already on this device.
class SpeakerClip {
  const SpeakerClip({
    required this.audioPath,
    required this.startMs,
    required this.endMs,
  });

  final String audioPath;
  final int startMs;
  final int endMs;
}

/// Plays a clip from a local file. It has no network call.
abstract class LocalClipPlayer {
  Future<void> play(SpeakerClip clip);
}

String speakerKeyOf(TranscriptSegment segment) {
  final id = segment.speakerId?.trim();
  if (id != null && id.isEmpty == false) return id;
  final label = segment.speakerLabel?.trim();
  if (label != null && label.isNotEmpty) return 'label:$label';
  return 'speaker';
}

/// A key that may be stored on this device. A label-only group is not one.
String? rememberedSpeakerId(String speakerKey) {
  if (speakerKey.isEmpty ||
      speakerKey == 'speaker' ||
      speakerKey.startsWith('label:')) {
    return null;
  }
  return speakerKey;
}

List<SpeakerGroup> groupSpeakers(List<TranscriptSegment> segments) {
  final order = <String>[];
  final buckets = <String, List<TranscriptSegment>>{};
  for (final segment in segments) {
    final key = speakerKeyOf(segment);
    final bucket = buckets.putIfAbsent(key, () {
      order.add(key);
      return <TranscriptSegment>[];
    });
    bucket.add(segment);
  }
  return [
    for (final key in order)
      SpeakerGroup(
        speakerKey: key,
        label: _label(buckets[key]!),
        segments: List.unmodifiable(buckets[key]!),
        speakerId: rememberedSpeakerId(key),
      ),
  ];
}

/// Every segment with [speakerKey] shows [name]. The words of the line stay.
List<TranscriptSegment> renameSpeakerSegments(
  List<TranscriptSegment> segments,
  String speakerKey,
  String name,
) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return segments;
  return [
    for (final segment in segments)
      if (speakerKeyOf(segment) == speakerKey)
        segment.copyWith(speakerLabel: trimmed)
      else
        segment,
  ];
}

/// Applies names this device already remembers. Match is the speaker id only.
CapturedMeeting applySpeakerNames(
  CapturedMeeting meeting,
  Map<String, String> namesBySpeakerId,
) {
  if (namesBySpeakerId.isEmpty) return meeting;
  var changed = false;
  final lines = <TranscriptSegment>[];
  for (final segment in meeting.transcript) {
    final id = segment.speakerId?.trim();
    final remembered = id == null || id.isEmpty
        ? null
        : namesBySpeakerId[id]?.trim();
    if (remembered == null ||
        remembered.isEmpty ||
        remembered == segment.speakerLabel) {
      lines.add(segment);
      continue;
    }
    changed = true;
    lines.add(segment.copyWith(speakerLabel: remembered));
  }
  if (!changed) return meeting;
  return meeting.copyWith(transcript: lines);
}

/// The clip is a slice of [audioPath]. A web address is refused.
SpeakerClip? clipForSpeaker({
  required String? audioPath,
  required List<TranscriptSegment> segments,
}) {
  final path = audioPath?.trim() ?? '';
  if (path.isEmpty) return null;
  final lower = path.toLowerCase();
  if (lower.startsWith('http://') || lower.startsWith('https://')) return null;
  for (final segment in segments) {
    final start = segment.startMs;
    if (start == null || start < 0) continue;
    final end = segment.endMs;
    final natural = end != null && end > start ? end : start + speakerClipMaxMs;
    final clipped = natural - start > speakerClipMaxMs
        ? start + speakerClipMaxMs
        : natural;
    return SpeakerClip(audioPath: path, startMs: start, endMs: clipped);
  }
  return null;
}

String _label(List<TranscriptSegment> segments) {
  final name = segments.first.speakerLabel?.trim();
  if (name != null && name.isNotEmpty) return name;
  return 'Speaker';
}

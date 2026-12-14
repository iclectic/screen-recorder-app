import 'meeting_ask.dart';

/// A moment in the recording kept on this device.
class ReplayCue {
  const ReplayCue({required this.audioPath, required this.startMs});

  final String audioPath;
  final int startMs;
}

/// Plays the kept recording from a moment in the file. It has no network call.
abstract class MeetingReplay {
  Future<void> playFrom(ReplayCue cue);
}

/// True for a file path. A web address is not a recording on this device.
bool isLocalRecording(String path) {
  final lower = path.trim().toLowerCase();
  if (lower.isEmpty) return false;
  return !lower.startsWith('http://') && !lower.startsWith('https://');
}

/// Where to put playback for an Ask hit. The file stays on the device.
ReplayCue? replayFromAskHit({
  required String? audioPath,
  required MeetingAskHit hit,
}) {
  final path = audioPath?.trim() ?? '';
  if (!isLocalRecording(path)) return null;
  final start = hit.startMs;
  if (start == null || start < 0) return null;
  return ReplayCue(audioPath: path, startMs: start);
}

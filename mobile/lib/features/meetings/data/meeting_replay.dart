import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/intelligence/replay.dart';

/// Plays the meeting file from a quote. The file is read from this device.
final meetingReplayProvider = Provider<MeetingReplay>((ref) {
  final player = JustAudioMeetingReplay();
  ref.onDispose(player.dispose);
  return player;
});

class JustAudioMeetingReplay implements MeetingReplay {
  final AudioPlayer _player = AudioPlayer();

  Future<void> dispose() => _player.dispose();

  @override
  Future<void> playFrom(ReplayCue cue) async {
    if (!isLocalRecording(cue.audioPath)) {
      throw StateError('Replay plays the recording on this device.');
    }
    await _player.setFilePath(cue.audioPath);
    await _player.seek(Duration(milliseconds: cue.startMs));
    await _player.play();
  }
}

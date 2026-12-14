import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/intelligence/speaker_names.dart';

/// Plays a speaker clip from the recording kept on this device.
final localClipPlayerProvider = Provider<LocalClipPlayer>((ref) {
  final player = JustAudioClipPlayer();
  ref.onDispose(player.dispose);
  return player;
});

class JustAudioClipPlayer implements LocalClipPlayer {
  final AudioPlayer _player = AudioPlayer();

  Future<void> dispose() => _player.dispose();

  @override
  Future<void> play(SpeakerClip clip) async {
    final path = clip.audioPath.trim().toLowerCase();
    if (path.startsWith('http://') || path.startsWith('https://')) {
      throw StateError(
        'A speaker clip plays from the recording on this device.',
      );
    }
    await _player.setFilePath(clip.audioPath);
    await _player.setClip(
      start: Duration(milliseconds: clip.startMs),
      end: Duration(milliseconds: clip.endMs),
    );
    await _player.play();
  }
}

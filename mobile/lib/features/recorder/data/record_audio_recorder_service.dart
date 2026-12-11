import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'audio_recorder_service.dart';

/// On-device microphone capture using the platform recorder.
///
/// Files are written under the app documents directory. This service never
/// uploads them.
class RecordAudioRecorderService implements AudioRecorderService {
  RecordAudioRecorderService({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start(String path) {
    return _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
  }

  @override
  Future<void> pause() => _recorder.pause();

  @override
  Future<void> resume() => _recorder.resume();

  @override
  Future<String?> stop() => _recorder.stop();
}

class AppRecordingPathProvider implements RecordingPathProvider {
  @override
  Future<String> newRecordingPath() async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/nimiteim-recordings');
    await folder.create(recursive: true);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return '${folder.path}/nimiteim-$stamp.m4a';
  }

  @override
  Future<void> deleteIfPresent(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }
}

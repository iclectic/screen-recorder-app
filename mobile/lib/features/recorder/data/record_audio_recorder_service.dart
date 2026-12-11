import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'audio_recorder_service.dart';

/// On-device microphone capture using the platform recorder.
///
/// [start] opens the file and the platform writes into it for the whole take.
/// A crash mid-meeting leaves that file on disk. This service never uploads it.
class RecordAudioRecorderService implements AudioRecorderService {
  RecordAudioRecorderService({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;
  final StreamController<RecordingIncident> _incidents =
      StreamController<RecordingIncident>.broadcast();
  StreamSubscription<RecordState>? _states;
  bool _capturing = false;
  var _sessionReady = false;

  @override
  bool get isCapturing => _capturing;

  @override
  bool get canResumeAfterInterruption => true;

  @override
  bool get keepsIndicatorWhenBackgrounded => false;

  @override
  Stream<RecordingIncident> get incidents => _incidents.stream;

  @override
  Future<bool> hasPermission() => _recorder.hasPermission();

  @override
  Future<void> start(String path) async {
    await _listenForInterruptions();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path: path,
    );
    _capturing = true;
    _states ??= _recorder.onStateChanged().listen(
      (state) {
        _capturing = state == RecordState.record;
      },
      onError: (Object error) {
        if (_incidents.isClosed) return;
        final text = error.toString().toLowerCase();
        if (text.contains('permission')) {
          _incidents.add(RecordingIncident.permissionRevoked);
        } else if (text.contains('space') ||
            text.contains('enospc') ||
            text.contains('disk')) {
          _incidents.add(RecordingIncident.diskFull);
        }
      },
    );
  }

  @override
  Future<void> pause() async {
    await _recorder.pause();
    _capturing = false;
  }

  @override
  Future<void> resume() async {
    await _recorder.resume();
    _capturing = true;
  }

  @override
  Future<String?> stop() async {
    final path = await _recorder.stop();
    _capturing = false;
    return path;
  }

  Future<void> _listenForInterruptions() async {
    if (_sessionReady) return;
    _sessionReady = true;
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.speech());
      session.interruptionEventStream.listen((event) {
        if (!event.begin || event.type == AudioInterruptionType.duck) return;
        if (!_incidents.isClosed) {
          _incidents.add(RecordingIncident.micInterrupted);
        }
      });
    } catch (_) {
      // The take still records. Interruption reports are best-effort.
    }
  }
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

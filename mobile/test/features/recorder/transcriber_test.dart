import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/meeting_ask.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/core/models/transcript_segment.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/memory/data/meeting_store.dart';
import 'package:nimiteim/features/recorder/application/recorder_controller.dart';
import 'package:nimiteim/features/recorder/data/audio_recorder_service.dart';
import 'package:nimiteim/features/recorder/data/transcriber.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('empty audio is silence and a missing file is a failure', () async {
    final logs = <TranscriptErrorCode>[];
    final transcriber = OnDeviceTranscriber(log: logs.add);
    final dir = await Directory.systemTemp.createTemp('nimiteim-audio');
    final empty = File('${dir.path}/empty.m4a');
    await empty.writeAsString('');

    final silence = await transcriber.transcribe(empty.path);
    expect(silence.error, TranscriptErrorCode.silence);
    expect(silence.notice, contains('audio file was kept'));
    expect(logs, [TranscriptErrorCode.silence]);

    final missing = await transcriber.transcribe('${dir.path}/missing.m4a');
    expect(missing.error, TranscriptErrorCode.failed);
    expect(logs, [TranscriptErrorCode.silence, TranscriptErrorCode.failed]);
    await dir.delete(recursive: true);
  });

  test('a local failure logs the code and not the transcript text', () async {
    final logs = <String>[];
    final transcriber = OnDeviceTranscriber(
      decoder: _ThrowingDecoder('secret phrase from the room'),
      log: (code) => logs.add(code.name),
    );
    final dir = await Directory.systemTemp.createTemp('nimiteim-audio');
    final file = File('${dir.path}/take.m4a');
    await file.writeAsString('not-empty');

    final result = await transcriber.transcribe(file.path);
    expect(result.error, TranscriptErrorCode.failed);
    expect(logs, ['failed']);
    expect(logs.join(), isNot(contains('secret')));
    expect(result.notice, isNot(contains('secret')));
    await dir.delete(recursive: true);
  });

  test(
    'on-device transcription does not change when run again offline',
    () async {
      final dir = await Directory.systemTemp.createTemp('nimiteim-audio');
      final file = File('${dir.path}/take.m4a');
      await file.writeAsString('not-empty');
      const line = TimedUtterance(
        startMs: 1000,
        endMs: 2400,
        text: 'Ship the proposal',
      );
      final decoder = _FixedDecoder([line]);
      final first = OnDeviceTranscriber(decoder: decoder, log: (_) {});
      final second = OnDeviceTranscriber(decoder: decoder, log: (_) {});

      final online = await first.transcribe(file.path);
      final offline = await second.transcribe(file.path);

      expect(online.lines.single.text, offline.lines.single.text);
      expect(online.error, isNull);
      expect(decoder.paths, [file.path, file.path]);
      await dir.delete(recursive: true);
    },
  );

  test('editing a segment updates the saved row and Ask finds it', () async {
    final dir = await Directory.systemTemp.createTemp('nimiteim-edit');
    final store = SqliteMeetingStore('${dir.path}/meetings.db');
    final memory = MeetingMemoryController(store);
    final meeting = CapturedMeeting(
      id: 'local-1',
      title: 'Client call',
      template: NoteTemplate.client,
      capturedAt: DateTime.utc(2026, 3, 1),
      duration: const Duration(minutes: 4),
      audioPath: '/tmp/nimiteim-test.m4a',
      notes: const MeetingNotes(
        id: 'local-1-notes',
        meetingId: 'local-1',
        summary: 'A short call',
      ),
      transcript: const [
        TranscriptSegment(
          id: 'local-1-seg-0',
          meetingId: 'local-1',
          speakerLabel: 'Speaker',
          text: 'Hello',
        ),
      ],
    );
    await memory.add(meeting);
    final edited = meeting.transcript.single.copyWith(
      text: 'The pilot price stays',
    );
    await memory.updateTranscript(meeting.id, transcript: [edited]);

    final hits = askMeetings(memory.state, 'pilot price');
    expect(hits.single.quote, 'The pilot price stays');

    await store.close();
    final reopened = SqliteMeetingStore('${dir.path}/meetings.db');
    final loaded = await reopened.load();
    expect(loaded.single.transcript.single.text, 'The pilot price stays');
    expect(loaded.single.audioPath, meeting.audioPath);
    await reopened.close();
    await dir.delete(recursive: true);
  });

  test('success, silence, and unsupported rows match after reopen', () async {
    final dir = await Directory.systemTemp.createTemp('nimiteim-rows');
    final spoken = File('${dir.path}/spoken.m4a');
    await spoken.writeAsString('bytes');
    final quiet = File('${dir.path}/quiet.m4a');
    await quiet.writeAsString('');

    final success = await _keptRow(
      databasePath: '${dir.path}/success.db',
      audioPath: spoken.path,
      transcriber: OnDeviceTranscriber(
        decoder: _FixedDecoder(const [
          TimedUtterance(startMs: 10, endMs: 80, text: 'Ship the proposal'),
        ]),
      ),
    );
    expect(success.transcript.single.text, 'Ship the proposal');
    expect(success.transcript.single.speakerLabel, 'Speaker');
    expect(success.transcript.single.startMs, 10);
    expect(success.transcript.single.endMs, 80);
    expect(success.audioPath, spoken.path);

    final silence = await _keptRow(
      databasePath: '${dir.path}/silence.db',
      audioPath: quiet.path,
      transcriber: OnDeviceTranscriber(),
    );
    expect(silence.transcript, isEmpty);
    expect(silence.transcriptNotice, contains('No speech'));
    expect(silence.audioPath, quiet.path);

    final unsupported = await _keptRow(
      databasePath: '${dir.path}/unsupported.db',
      audioPath: spoken.path,
      transcriber: OnDeviceTranscriber(),
    );
    expect(unsupported.transcript, isEmpty);
    expect(unsupported.transcriptNotice, contains('cannot transcribe'));
    expect(unsupported.audioPath, spoken.path);

    await dir.delete(recursive: true);
  });
}

Future<CapturedMeeting> _keptRow({
  required String databasePath,
  required String audioPath,
  required Transcriber transcriber,
}) async {
  final store = SqliteMeetingStore(databasePath);
  final memory = MeetingMemoryController(store);
  final controller = RecorderController(
    recorder: _PathRecorder(audioPath),
    paths: _FixedPath(audioPath),
    memory: memory,
    transcriber: transcriber,
    clock: _StillClock(),
    idFactory: () => 'local-1',
  );
  await controller.start();
  await controller.stop();
  await pumpEventQueue();
  final kept = await controller.keep(
    title: 'Ada pilot',
    summary: '',
    decisionsText: '',
    actionsText: '',
    transcriptText: '',
  );
  expect(kept, isNotNull);
  controller.dispose();
  await store.close();
  final reopened = SqliteMeetingStore(databasePath);
  final loaded = await reopened.load();
  await reopened.close();
  return loaded.single;
}

class _ThrowingDecoder implements LocalSpeechDecoder {
  _ThrowingDecoder(this.secret);

  final String secret;

  @override
  Future<List<TimedUtterance>?> decode(String audioPath) async {
    throw StateError(secret);
  }
}

class _PathRecorder implements AudioRecorderService {
  _PathRecorder(this.path);

  final String path;
  bool capturing = false;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start(String path) async {
    capturing = true;
  }

  @override
  Future<void> pause() async {
    capturing = false;
  }

  @override
  Future<void> resume() async {
    capturing = true;
  }

  @override
  Future<String?> stop() async {
    capturing = false;
    return path;
  }

  @override
  bool get isCapturing => capturing;

  @override
  bool get canResumeAfterInterruption => true;

  @override
  bool get keepsIndicatorWhenBackgrounded => false;

  @override
  Stream<RecordingIncident> get incidents => const Stream.empty();
}

class _FixedPath implements RecordingPathProvider {
  _FixedPath(this.path);

  final String path;

  @override
  Future<String> newRecordingPath() async => path;

  @override
  Future<void> deleteIfPresent(String path) async {}
}

class _StillClock implements ElapsedClock {
  @override
  void start(void Function() onTick) {}

  @override
  void stop() {}
}

class _FixedDecoder implements LocalSpeechDecoder {
  _FixedDecoder(this.lines);

  final List<TimedUtterance> lines;
  final paths = <String>[];

  @override
  Future<List<TimedUtterance>?> decode(String audioPath) async {
    paths.add(audioPath);
    return lines;
  }
}

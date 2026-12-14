import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/meeting_ask.dart';
import 'package:nimiteim/core/intelligence/meeting_brief.dart';
import 'package:nimiteim/core/intelligence/note_draft.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/intelligence/replay.dart';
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

  test('record, keep, transcribe, brief, and ask with the radio off', () async {
    final dir = await Directory.systemTemp.createTemp('nimiteim-offline');
    final audio = File('${dir.path}/take.m4a');
    await audio.writeAsBytes(const [1, 2, 3, 4]);
    final logs = <String>[];
    var networkCalls = 0;
    final store = SqliteMeetingStore('${dir.path}/meetings.db');
    final memory = MeetingMemoryController(store);
    final controller = RecorderController(
      recorder: _Recorder(),
      paths: _Paths(audio.path),
      memory: memory,
      transcriber: OnDeviceTranscriber(
        decoder: _Decoder(const [
          TimedUtterance(
            startMs: 4000,
            endMs: 6000,
            text: 'Ship the proposal on Friday.',
          ),
        ]),
        log: (code) => logs.add(code.name),
      ),
      networkDrafter: () {
        networkCalls += 1;
        return const OnDeviceNoteDrafter();
      },
      clock: _Clock(),
      now: () => DateTime(2026, 12, 14, 15),
      idFactory: () => 'offline-1',
    );

    await controller.start();
    await controller.stop();
    await pumpEventQueue();
    expect(controller.state.draft.single.text, 'Ship the proposal on Friday.');
    expect(logs.join(' '), isNot(contains('Ship the proposal')));

    await controller.draftOnDevice(const [
      'Summary: We kept the pilot.',
      'Decision: Price stays at the pilot rate',
    ]);
    expect(networkCalls, 0);

    final kept = await controller.keep(
      title: 'Design review',
      summary: controller.state.noteDraft?.textFor('Summary') ?? '',
      decisionsText: controller.state.noteDraft?.textFor('Decisions') ?? '',
      actionsText: 'Send the deck',
      transcriptText: '',
    );
    expect(kept, isNotNull);
    expect(networkCalls, 0);

    await store.close();
    final reopened = SqliteMeetingStore('${dir.path}/meetings.db');
    final loaded = await reopened.load();
    final brief = buildMeetingBrief(loaded);
    expect(brief.openActions.single.text, 'Send the deck');
    expect(brief.recentDecisions.single.text, 'Price stays at the pilot rate');

    final hit = askMeetings(loaded, 'proposal').single;
    expect(hit.quote, 'Ship the proposal on Friday.');
    expect(hit.startMs, 4000);
    final cue = replayFromAskHit(audioPath: loaded.single.audioPath, hit: hit);
    expect(cue?.audioPath, audio.path);
    expect(cue?.startMs, 4000);
    expect(cue!.audioPath.startsWith('http'), isFalse);
    expect(networkCalls, 0);

    controller.dispose();
    await reopened.close();
    await dir.delete(recursive: true);
  });
}

class _Decoder implements LocalSpeechDecoder {
  const _Decoder(this.lines);

  final List<TimedUtterance> lines;

  @override
  Future<List<TimedUtterance>?> decode(String audioPath) async => lines;
}

class _Recorder implements AudioRecorderService {
  String? path;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start(String path) async {
    this.path = path;
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<String?> stop() async => path;

  @override
  bool get isCapturing => false;

  @override
  bool get canResumeAfterInterruption => true;

  @override
  bool get keepsIndicatorWhenBackgrounded => false;

  @override
  Stream<RecordingIncident> get incidents => const Stream.empty();
}

class _Paths implements RecordingPathProvider {
  _Paths(this.path);

  final String path;

  @override
  Future<String> newRecordingPath() async => path;

  @override
  Future<void> deleteIfPresent(String path) async {}
}

class _Clock implements ElapsedClock {
  @override
  void start(void Function() onTick) {}

  @override
  void stop() {}
}

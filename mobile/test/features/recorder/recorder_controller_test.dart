import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/memory/data/meeting_store.dart';
import 'package:nimiteim/features/recorder/application/recorder_controller.dart';
import 'package:nimiteim/features/recorder/data/audio_recorder_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late FakeAudioRecorder recorder;
  late FakePaths paths;
  late MemoryMeetingStore store;
  late MeetingMemoryController memory;
  late ManualClock clock;
  late RecorderController controller;

  setUp(() {
    recorder = FakeAudioRecorder();
    paths = FakePaths();
    store = MemoryMeetingStore();
    memory = MeetingMemoryController(
      store,
      deleteAudio: (path) => paths.deleteIfPresent(path),
    );
    clock = ManualClock();
    controller = RecorderController(
      recorder: recorder,
      paths: paths,
      memory: memory,
      clock: clock,
      now: () => DateTime(2026, 4, 2, 9),
      idFactory: () => 'local-1',
    );
  });

  tearDown(() => controller.dispose());

  test('recording shows elapsed time only while the mic is running', () async {
    await controller.start();
    expect(controller.state.phase, RecorderPhase.recording);
    expect(recorder.starts, 1);
    expect(controller.state.audioPath, '/tmp/nimiteim-test.m4a');

    clock.tick();
    expect(controller.state.formattedElapsed, '00:01');

    await controller.pause();
    clock.tick();
    expect(controller.state.phase, RecorderPhase.paused);
    expect(controller.state.formattedElapsed, '00:01');

    controller.setTemplate(NoteTemplate.standup);
    expect(controller.state.template, NoteTemplate.general);

    await controller.resume();
    clock.tick();
    expect(controller.state.formattedElapsed, '00:02');
  });

  test('keep stores notes on device and does not upload', () async {
    controller.setTemplate(NoteTemplate.client);
    await controller.start();
    await controller.stop();

    final kept = await controller.keep(
      title: 'Ada pilot',
      summary: 'Ada wants the pilot to stay.',
      decisionsText: 'Price stays\n\nReview in June',
      actionsText: 'Send the revised scope',
      transcriptText: 'Ada: Ship the proposal on Friday\nBen: I will send it',
    );

    expect(kept, isNotNull);
    expect(memory.state.single.id, 'local-1');
    expect(memory.state.single.template, NoteTemplate.client);
    expect(memory.state.single.notes.keyDecisions, [
      'Price stays',
      'Review in June',
    ]);
    expect(
      memory.state.single.actions.single.description,
      'Send the revised scope',
    );
    expect(memory.state.single.transcript.first.speakerLabel, 'Ada');
    expect(
      memory.state.single.transcript.first.text,
      'Ship the proposal on Friday',
    );
    expect(memory.state.single.audioPath, isNotNull);
    expect(controller.state.phase, RecorderPhase.consent);
  });

  test('denied microphone permission never starts a file', () async {
    recorder.allow = false;
    await controller.start();
    expect(controller.state.phase, RecorderPhase.consent);
    expect(controller.state.error, contains('Microphone permission'));
    expect(recorder.starts, 0);
    expect(memory.state, isEmpty);
  });

  test('discard deletes the audio file', () async {
    await controller.start();
    await controller.stop();
    await controller.discard();
    expect(paths.deleted, '/tmp/nimiteim-test.m4a');
    expect(controller.state.audioPath, isNull);
    expect(memory.state, isEmpty);
  });

  test('a failed save stays on the review screen', () async {
    controller.dispose();
    final failing = MeetingMemoryController(_ThrowingStore());
    controller = RecorderController(
      recorder: recorder,
      paths: paths,
      memory: failing,
      clock: clock,
      now: () => DateTime(2026, 4, 2, 9),
      idFactory: () => 'local-1',
    );
    await controller.start();
    await controller.stop();
    final kept = await controller.keep(
      title: 'Ada pilot',
      summary: 'Ada wants the pilot to stay.',
      decisionsText: '',
      actionsText: '',
      transcriptText: '',
    );
    expect(kept, isNull);
    expect(controller.state.phase, RecorderPhase.review);
    expect(controller.state.error, 'The note was not kept. Try again.');
    expect(failing.state, isEmpty);
  });

  test('the timer does not advance when the recorder is not writing', () async {
    await controller.start();
    recorder.capturing = false;
    clock.tick();
    expect(controller.state.formattedElapsed, '00:00');
  });

  test('another app taking the mic pauses and the indicator matches', () async {
    await controller.start();
    await controller.onMicInterrupted();
    expect(controller.state.phase, RecorderPhase.paused);
    expect(controller.state.error, contains('another app'));
    expect(paths.deleted, isNull);
    expect(controller.state.audioPath, isNotNull);
  });

  test(
    'a mic that cannot resume stops into review and keeps the file',
    () async {
      recorder.canResume = false;
      await controller.start();
      await controller.onMicInterrupted();
      expect(controller.state.phase, RecorderPhase.review);
      expect(controller.state.audioPath, '/tmp/nimiteim-test.m4a');
      expect(paths.deleted, isNull);
      expect(controller.state.error, contains('audio so far was kept'));
    },
  );

  test('permission revoked and disk full keep the partial file', () async {
    await controller.start();
    recorder.emit(RecordingIncident.permissionRevoked);
    await pumpEventQueue();
    expect(controller.state.phase, RecorderPhase.review);
    expect(controller.state.error, contains('permission'));
    expect(paths.deleted, isNull);

    await controller.discard();
    await controller.start();
    await controller.onDiskFull();
    expect(controller.state.phase, RecorderPhase.review);
    expect(controller.state.error, contains('out of space'));
    expect(controller.state.audioPath, '/tmp/nimiteim-test.m4a');
  });

  test(
    'leaving the screen stops the take unless a system indicator stays up',
    () async {
      await controller.start();
      await controller.onBackgrounded();
      expect(controller.state.phase, RecorderPhase.review);
      expect(controller.state.error, contains('left the screen'));
      expect(paths.deleted, isNull);

      await controller.discard();
      recorder.keepsIndicator = true;
      await controller.start();
      await controller.onBackgrounded();
      expect(controller.state.phase, RecorderPhase.recording);
      expect(controller.state.audioPath, isNotNull);
    },
  );

  test('a partial file can be kept through the sqlite store', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dir = await Directory.systemTemp.createTemp('nimiteim-partial');
    final database = SqliteMeetingStore('${dir.path}/meetings.db');
    final sqliteMemory = MeetingMemoryController(database);
    await sqliteMemory.ready;
    final sqliteController = RecorderController(
      recorder: recorder,
      paths: paths,
      memory: sqliteMemory,
      clock: clock,
      now: () => DateTime(2026, 4, 2, 9),
      idFactory: () => 'local-partial',
    );
    await sqliteController.start();
    await sqliteController.onDiskFull();
    final kept = await sqliteController.keep(
      title: 'Partial',
      summary: 'Stopped early',
      decisionsText: 'Ship Friday',
      actionsText: 'Send the scope',
      transcriptText: 'Ada: Keep going',
    );
    expect(kept, isNotNull);
    await database.close();
    sqliteController.dispose();

    final reopened = SqliteMeetingStore('${dir.path}/meetings.db');
    final loaded = await reopened.load();
    expect(loaded.single.title, 'Partial');
    expect(loaded.single.audioPath, '/tmp/nimiteim-test.m4a');
    expect(loaded.single.notes.keyDecisions, ['Ship Friday']);
    expect(loaded.single.actions.single.description, 'Send the scope');
    await reopened.close();
    await dir.delete(recursive: true);
  });
}

class _ThrowingStore implements MeetingStore {
  @override
  Future<List<CapturedMeeting>> load() async => const [];

  @override
  Future<void> save(CapturedMeeting meeting) async {
    throw StateError('disk');
  }

  @override
  Future<void> delete(String id) async {}

  @override
  Future<void> close() async {}
}

class FakeAudioRecorder implements AudioRecorderService {
  bool allow = true;
  String? path;
  int starts = 0;
  bool capturing = false;
  bool canResume = true;
  bool keepsIndicator = false;
  final _incidents = StreamController<RecordingIncident>.broadcast();

  void emit(RecordingIncident incident) => _incidents.add(incident);

  @override
  Future<bool> hasPermission() async => allow;

  @override
  Future<void> start(String path) async {
    this.path = path;
    starts += 1;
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
  bool get canResumeAfterInterruption => canResume;

  @override
  bool get keepsIndicatorWhenBackgrounded => keepsIndicator;

  @override
  Stream<RecordingIncident> get incidents => _incidents.stream;
}

class FakePaths implements RecordingPathProvider {
  String? deleted;

  @override
  Future<String> newRecordingPath() async => '/tmp/nimiteim-test.m4a';

  @override
  Future<void> deleteIfPresent(String path) async {
    deleted = path;
  }
}

class ManualClock implements ElapsedClock {
  void Function()? onTick;

  @override
  void start(void Function() onTick) {
    this.onTick = onTick;
  }

  @override
  void stop() {
    onTick = null;
  }

  void tick() => onTick?.call();
}

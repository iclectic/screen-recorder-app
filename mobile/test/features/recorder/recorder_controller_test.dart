import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/recorder/application/recorder_controller.dart';
import 'package:nimiteim/features/recorder/data/audio_recorder_service.dart';

void main() {
  late FakeAudioRecorder recorder;
  late FakePaths paths;
  late MeetingMemoryController memory;
  late ManualClock clock;
  late RecorderController controller;

  setUp(() {
    recorder = FakeAudioRecorder();
    paths = FakePaths();
    memory = MeetingMemoryController();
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

    final kept = controller.keep(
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
}

class FakeAudioRecorder implements AudioRecorderService {
  bool allow = true;
  String? path;
  int starts = 0;

  @override
  Future<bool> hasPermission() async => allow;

  @override
  Future<void> start(String path) async {
    this.path = path;
    starts += 1;
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<String?> stop() async => path;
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

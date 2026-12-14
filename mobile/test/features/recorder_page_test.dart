import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/features/conference/presentation/create_conference_page.dart';
import 'dart:async';

import 'package:nimiteim/core/intelligence/note_draft.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/memory/data/meeting_store.dart';
import 'package:nimiteim/features/recorder/application/recorder_controller.dart';
import 'package:nimiteim/features/recorder/data/audio_recorder_service.dart';
import 'package:nimiteim/features/recorder/data/transcriber.dart';
import 'package:nimiteim/features/recorder/presentation/recorder_page.dart';

void main() {
  testWidgets('RecorderPage asks before the microphone starts', (tester) async {
    final clock = _ManualClock();
    final controller = RecorderController(
      recorder: _FakeAudioRecorder(),
      paths: _FakePaths(),
      memory: MeetingMemoryController(MemoryMeetingStore()),
      transcriber: _ReadyTranscriber(TranscriptResult.unsupported()),
      clock: clock,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recorderControllerProvider.overrideWith((ref) => controller),
        ],
        child: const MaterialApp(home: RecorderPage()),
      ),
    );

    final semantics = tester.ensureSemantics();

    expect(find.text('Start recording'), findsOneWidget);
    expect(find.textContaining('stays on this device'), findsOneWidget);
    expect(find.text('Recording'), findsNothing);

    final started = Stopwatch()..start();
    await tester.tap(find.text('Start recording'));
    await tester.pumpAndSettle();
    started.stop();

    expect(find.text('Recording'), findsWidgets);
    expect(find.bySemanticsLabel('Recording in progress'), findsWidgets);
    expect(started.elapsed, lessThan(const Duration(milliseconds: 500)));
    clock.tick();
    await tester.pump();
    expect(find.text('00:01'), findsOneWidget);

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('Keep this conversation'), findsOneWidget);
    expect(
      find.text('Keep on this device', skipOffstage: false),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('review shows on-device progress and Keep still works', (
    tester,
  ) async {
    final gate = Completer<TranscriptResult>();
    final memory = MeetingMemoryController(MemoryMeetingStore());
    final controller = RecorderController(
      recorder: _FakeAudioRecorder(),
      paths: _FakePaths(),
      memory: memory,
      transcriber: _GateTranscriber(gate),
      clock: _ManualClock(),
    );

    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recorderControllerProvider.overrideWith((ref) => controller),
        ],
        child: const MaterialApp(home: RecorderPage()),
      ),
    );

    await tester.tap(find.text('Start recording'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop'));
    await tester.pump();
    expect(find.text('Transcribing on this device'), findsOneWidget);

    await tester.tap(find.text('Keep on this device'));
    await tester.pump();
    expect(memory.state, isNotEmpty);

    gate.complete(
      TranscriptResult.lines(const [
        TimedUtterance(startMs: 0, endMs: 500, text: 'Ship the proposal'),
      ]),
    );
    await tester.pumpAndSettle();
    expect(memory.state.single.transcript.single.text, 'Ship the proposal');
    expect(memory.state.single.transcript.single.speakerLabel, 'Speaker');
  });

  testWidgets('editing a drafted field is what Keep stores', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final memory = MeetingMemoryController(MemoryMeetingStore());
    final controller = RecorderController(
      recorder: _FakeAudioRecorder(),
      paths: _FakePaths(),
      memory: memory,
      transcriber: _ReadyTranscriber(
        TranscriptResult.lines(const [
          TimedUtterance(
            startMs: 0,
            endMs: 100,
            text: 'Summary: The pilot stays',
          ),
          TimedUtterance(
            startMs: 100,
            endMs: 200,
            text: 'Point: Price was open',
          ),
          TimedUtterance(
            startMs: 200,
            endMs: 300,
            text: 'Decision: Price stays',
          ),
        ]),
      ),
      clock: _ManualClock(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recorderControllerProvider.overrideWith((ref) => controller),
        ],
        child: const MaterialApp(home: RecorderPage()),
      ),
    );

    await tester.tap(find.text('Start recording'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('The pilot stays'), findsOneWidget);
    expect(
      find.text(
        'Filled on this device from the transcript. Edit any field before you keep it.',
      ),
      findsOneWidget,
    );

    await tester.enterText(
      find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == 'Summary',
      ),
      'The pilot price changed',
    );
    await tester.tap(find.text('Keep on this device'));
    await tester.pumpAndSettle();

    expect(memory.state.single.notes.summary, 'The pilot price changed');
    expect(memory.state.single.notes.keyPoints, ['Price was open']);
    expect(memory.state.single.notes.keyDecisions, ['Price stays']);
  });

  testWidgets('the network button is what constructs the network drafter', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var built = 0;
    final controller = RecorderController(
      recorder: _FakeAudioRecorder(),
      paths: _FakePaths(),
      memory: MeetingMemoryController(MemoryMeetingStore()),
      transcriber: _ReadyTranscriber(TranscriptResult.unsupported()),
      networkDrafter: () {
        built += 1;
        return const NetworkNoteDrafter(send: unavailableNetworkDraft);
      },
      clock: _ManualClock(),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recorderControllerProvider.overrideWith((ref) => controller),
        ],
        child: const MaterialApp(home: RecorderPage()),
      ),
    );

    await tester.tap(find.text('Start recording'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(built, 0);

    await tester.tap(
      find.text(
        'Fill with the network. This sends the transcript off this device.',
      ),
    );
    await tester.pumpAndSettle();
    expect(built, 1);
    expect(find.text(NoteDraft.nothingSent), findsOneWidget);
  });

  testWidgets('CreateConferencePage placeholder renders for new meeting', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: CreateConferencePage()));
    expect(find.text('Start Meeting'), findsWidgets);
    expect(find.text('Conferencing coming soon'), findsOneWidget);
  });

  testWidgets('CreateConferencePage placeholder renders for joining', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: CreateConferencePage(meetingId: 'm1')),
    );
    expect(find.text('Join Meeting'), findsWidgets);
    expect(find.text('Joining coming soon'), findsOneWidget);
  });
}

class _ReadyTranscriber implements Transcriber {
  _ReadyTranscriber(this.result);

  final TranscriptResult result;

  @override
  Future<TranscriptResult> transcribe(String audioPath) async => result;
}

class _GateTranscriber implements Transcriber {
  _GateTranscriber(this.gate);

  final Completer<TranscriptResult> gate;

  @override
  Future<TranscriptResult> transcribe(String audioPath) => gate.future;
}

class _FakeAudioRecorder implements AudioRecorderService {
  String? path;
  bool capturing = false;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start(String path) async {
    this.path = path;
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

class _FakePaths implements RecordingPathProvider {
  @override
  Future<String> newRecordingPath() async => '/tmp/nimiteim-test.m4a';

  @override
  Future<void> deleteIfPresent(String path) async {}
}

class _ManualClock implements ElapsedClock {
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

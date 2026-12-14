import 'package:flutter_test/flutter_test.dart';
import 'package:nimiteim/core/intelligence/captured_meeting.dart';
import 'package:nimiteim/core/intelligence/device_sync.dart';
import 'package:nimiteim/core/intelligence/note_seal.dart';
import 'package:nimiteim/core/intelligence/note_template.dart';
import 'package:nimiteim/core/models/meeting_notes.dart';
import 'package:nimiteim/features/memory/application/meeting_memory.dart';
import 'package:nimiteim/features/memory/data/meeting_store.dart';
import 'package:nimiteim/features/recorder/application/recorder_controller.dart';
import 'package:nimiteim/features/recorder/data/audio_recorder_service.dart';

void main() {
  test(
    'a fresh install with sync off can record and does not upload',
    () async {
      final store = MemoryMeetingStore();
      final memory = MeetingMemoryController(store);
      await memory.ready;
      expect(memory.state, isEmpty);

      final sync = const DeviceSync();
      expect(sync.isOff, isTrue);
      expect(sync.notice, contains('stay on this device'));

      final meeting = CapturedMeeting(
        id: 'm1',
        title: 'Design review',
        template: NoteTemplate.general,
        capturedAt: DateTime(2026, 12, 14, 15),
        duration: const Duration(minutes: 5),
        notes: const MeetingNotes(id: 'm1-notes', meetingId: 'm1'),
      );
      var uploads = 0;
      publishKeptNotes(sync, [meeting], upload: () => uploads++);
      expect(uploads, 0);

      final controller = RecorderController(
        recorder: _Recorder(),
        paths: _Paths(),
        memory: memory,
        clock: _Clock(),
      );
      await controller.start();
      expect(controller.state.phase, RecorderPhase.recording);
      expect(uploads, 0);
      expect(memory.state, isEmpty);
      controller.dispose();
    },
  );

  test('sync on without a passphrase does not upload a readable note', () {
    const on = DeviceSync(enabled: true);
    expect(on.notice, contains('Set a sync passphrase'));
    var uploads = 0;
    publishKeptNotes(on, [
      CapturedMeeting(
        id: 'm1',
        title: 'Design review',
        template: NoteTemplate.general,
        capturedAt: DateTime(2026, 12, 14, 15),
        duration: const Duration(minutes: 5),
        notes: const MeetingNotes(id: 'm1-notes', meetingId: 'm1'),
      ),
    ], upload: () => uploads++);
    expect(uploads, 0);
  });

  test('a locked note is sent only for a signed-in person', () async {
    const ready = DeviceSync(enabled: true, passphraseReady: true);
    expect(ready.notice, contains('cannot read it'));
    const note = SealedNote(
      meetingId: 'm1',
      revision: 1,
      kdf: syncKdfName,
      iterations: 1000,
      salt: 'c2FsdA==',
      box: 'Y2lwaGVy',
    );
    final rows = <Map<String, Object>>[];
    final skipped = await publishSealedNotes(
      ready,
      const [note],
      signedIn: false,
      userId: 'user-1',
      upload: (row) async => rows.add(row),
    );
    expect(skipped, SyncSendResult.skipped);
    expect(rows, isEmpty);

    final sent = await publishSealedNotes(
      ready,
      const [note],
      signedIn: true,
      userId: 'user-1',
      upload: (row) async => rows.add(row),
    );
    expect(sent, SyncSendResult.sent);
    expect(rows.single['user_id'], 'user-1');
    expect(rows.single.keys, isNot(contains('title')));
  });
}

class _Recorder implements AudioRecorderService {
  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<void> start(String path) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<String?> stop() async => null;

  @override
  bool get isCapturing => true;

  @override
  bool get canResumeAfterInterruption => true;

  @override
  bool get keepsIndicatorWhenBackgrounded => false;

  @override
  Stream<RecordingIncident> get incidents => const Stream.empty();
}

class _Paths implements RecordingPathProvider {
  @override
  Future<String> newRecordingPath() async => '/tmp/nimiteim-sync.m4a';

  @override
  Future<void> deleteIfPresent(String path) async {}
}

class _Clock implements ElapsedClock {
  @override
  void start(void Function() onTick) {}

  @override
  void stop() {}
}

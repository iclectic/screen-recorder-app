import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/models/transcript_segment.dart';
import '../../recorder/data/record_audio_recorder_service.dart';
import '../data/meeting_store.dart';

/// Meetings kept on this device.
///
/// The list is what the widgets watch. The store is what survives a restart.
/// Nothing here uploads.
class MeetingMemoryController extends StateNotifier<List<CapturedMeeting>> {
  MeetingMemoryController(
    this._store, {
    List<CapturedMeeting>? seed,
    this.deleteAudio,
  }) : super(seed ?? const []) {
    _ready = seed != null ? Future<void>.value() : _load();
  }

  final MeetingStore _store;
  final Future<void> Function(String path)? deleteAudio;
  late final Future<void> _ready;

  /// Completes when the startup load has finished.
  Future<void> get ready => _ready;

  Future<void> _load() async {
    final meetings = await _store.load();
    if (!mounted) return;
    state = meetings;
  }

  Future<void> add(CapturedMeeting meeting) async {
    await _ready;
    await _store.save(meeting);
    if (!mounted) return;
    state = [meeting, ...state.where((item) => item.id != meeting.id)];
  }

  /// Replaces the transcript on a kept meeting. The audio path stays.
  Future<CapturedMeeting?> updateTranscript(
    String id, {
    List<TranscriptSegment>? transcript,
    String? notice,
  }) async {
    await _ready;
    final existing = byId(id);
    if (existing == null) return null;
    final updated = existing.copyWith(
      transcript: transcript,
      transcriptNotice: notice,
      clearTranscriptNotice: notice == null && transcript != null,
    );
    await _store.save(updated);
    if (!mounted) return updated;
    state = [
      for (final meeting in state)
        if (meeting.id == id) updated else meeting,
    ];
    return updated;
  }

  /// Removes the row and the audio file it points at.
  Future<void> delete(String id) async {
    await _ready;
    final existing = byId(id);
    await _store.delete(id);
    final path = existing?.audioPath;
    if (path != null) {
      await deleteAudio?.call(path);
    }
    if (!mounted) return;
    state = state.where((item) => item.id != id).toList();
  }

  CapturedMeeting? byId(String id) {
    for (final meeting in state) {
      if (meeting.id == id) return meeting;
    }
    return null;
  }
}

/// Overridden in `main` with the SQLite file. Tests keep the memory store.
final meetingStoreProvider = Provider<MeetingStore>((ref) {
  return MemoryMeetingStore();
});

/// Meetings already loaded before the first frame, when `main` has them.
/// Null means the controller loads from the store itself.
final meetingSeedProvider = Provider<List<CapturedMeeting>?>((ref) => null);

final meetingMemoryProvider =
    StateNotifierProvider<MeetingMemoryController, List<CapturedMeeting>>((
      ref,
    ) {
      final files = AppRecordingPathProvider();
      return MeetingMemoryController(
        ref.watch(meetingStoreProvider),
        seed: ref.watch(meetingSeedProvider),
        deleteAudio: files.deleteIfPresent,
      );
    });

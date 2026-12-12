import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/intelligence/note_draft.dart';
import '../../../core/intelligence/note_template.dart';
import '../../../core/models/action_item.dart';
import '../../../core/models/meeting_notes.dart';
import '../../../core/models/transcript_segment.dart';
import '../../memory/application/meeting_memory.dart';
import '../data/audio_recorder_service.dart';
import '../data/record_audio_recorder_service.dart';
import '../data/transcriber.dart';

/// Where the recorder screen is. [consent] is the only phase that can start
/// the microphone.
enum RecorderPhase { consent, recording, paused, review }

class RecorderState {
  const RecorderState({
    this.phase = RecorderPhase.consent,
    this.template = NoteTemplate.general,
    this.elapsed = Duration.zero,
    this.audioPath,
    this.error,
    this.busy = false,
    this.transcribing = false,
    this.transcriptNotice,
    this.draft = const [],
    this.noteDraft,
    this.draftNotice,
  });

  final RecorderPhase phase;
  final NoteTemplate template;
  final Duration elapsed;
  final String? audioPath;
  final String? error;
  final bool busy;
  final bool transcribing;
  final String? transcriptNotice;
  final List<TimedUtterance> draft;

  /// Fields filled from the transcript. The review screen copies these into
  /// the boxes until the person edits a box.
  final NoteDraft? noteDraft;

  /// Why a network draft did not change the fields.
  final String? draftNotice;

  bool get isLive =>
      phase == RecorderPhase.recording || phase == RecorderPhase.paused;

  String get formattedElapsed {
    final total = elapsed.inSeconds;
    final minutes = (total ~/ 60).toString().padLeft(2, '0');
    final seconds = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  RecorderState copyWith({
    RecorderPhase? phase,
    NoteTemplate? template,
    Duration? elapsed,
    String? audioPath,
    String? error,
    bool clearError = false,
    bool clearAudioPath = false,
    bool? busy,
    bool? transcribing,
    String? transcriptNotice,
    bool clearTranscriptNotice = false,
    List<TimedUtterance>? draft,
    NoteDraft? noteDraft,
    bool clearNoteDraft = false,
    String? draftNotice,
    bool clearDraftNotice = false,
  }) {
    return RecorderState(
      phase: phase ?? this.phase,
      template: template ?? this.template,
      elapsed: elapsed ?? this.elapsed,
      audioPath: clearAudioPath ? null : (audioPath ?? this.audioPath),
      error: clearError ? null : (error ?? this.error),
      busy: busy ?? this.busy,
      transcribing: transcribing ?? this.transcribing,
      transcriptNotice: clearTranscriptNotice
          ? null
          : (transcriptNotice ?? this.transcriptNotice),
      draft: draft ?? this.draft,
      noteDraft: clearNoteDraft ? null : (noteDraft ?? this.noteDraft),
      draftNotice: clearDraftNotice ? null : (draftNotice ?? this.draftNotice),
    );
  }
}

/// Ticks the elapsed time while a recording is running. Tests pass a manual clock.
abstract class ElapsedClock {
  void start(void Function() onTick);
  void stop();
}

class PeriodicElapsedClock implements ElapsedClock {
  Timer? _timer;

  @override
  void start(void Function() onTick) {
    stop();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => onTick());
  }

  @override
  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}

class RecorderController extends StateNotifier<RecorderState> {
  RecorderController({
    required AudioRecorderService recorder,
    required RecordingPathProvider paths,
    required MeetingMemoryController memory,
    Transcriber? transcriber,
    NoteDrafter? drafter,
    NoteDrafter Function()? networkDrafter,
    ElapsedClock? clock,
    DateTime Function()? now,
    String Function()? idFactory,
  }) : _recorder = recorder,
       _paths = paths,
       _memory = memory,
       _transcriber = transcriber ?? OnDeviceTranscriber(),
       _drafter = drafter ?? const OnDeviceNoteDrafter(),
       _networkDrafter = networkDrafter ?? _unavailableNetworkDrafter,
       _clock = clock ?? PeriodicElapsedClock(),
       _now = now ?? DateTime.now,
       _idFactory = idFactory,
       super(const RecorderState()) {
    _incidents = _recorder.incidents.listen((incident) {
      unawaited(_onIncident(incident));
    });
  }

  final AudioRecorderService _recorder;
  final RecordingPathProvider _paths;
  final MeetingMemoryController _memory;
  final Transcriber _transcriber;
  final NoteDrafter _drafter;
  final NoteDrafter Function() _networkDrafter;
  final ElapsedClock _clock;
  _PendingTake? _pending;
  final DateTime Function() _now;
  final String Function()? _idFactory;
  late final StreamSubscription<RecordingIncident> _incidents;

  void setTemplate(NoteTemplate template) {
    if (state.phase != RecorderPhase.consent) return;
    state = state.copyWith(template: template);
  }

  Future<void> start() async {
    if (state.phase != RecorderPhase.consent || state.busy) return;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final allowed = await _recorder.hasPermission();
      if (!allowed) {
        state = state.copyWith(
          busy: false,
          error: 'Microphone permission is required to record.',
        );
        return;
      }
      final path = await _paths.newRecordingPath();
      await _recorder.start(path);
      state = state.copyWith(
        phase: RecorderPhase.recording,
        audioPath: path,
        elapsed: Duration.zero,
        busy: false,
        clearError: true,
      );
      _clock.start(_onTick);
    } catch (_) {
      state = state.copyWith(
        busy: false,
        error: 'Could not start the recording. Try again.',
      );
    }
  }

  Future<void> pause() async {
    if (state.phase != RecorderPhase.recording || state.busy) return;
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _recorder.pause();
      _clock.stop();
      state = state.copyWith(phase: RecorderPhase.paused, busy: false);
    } catch (_) {
      state = state.copyWith(
        busy: false,
        error: 'Could not pause the recording.',
      );
    }
  }

  Future<void> resume() async {
    if (state.phase != RecorderPhase.paused || state.busy) return;
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _recorder.resume();
      state = state.copyWith(phase: RecorderPhase.recording, busy: false);
      _clock.start(_onTick);
    } catch (_) {
      state = state.copyWith(
        busy: false,
        error: 'Could not resume the recording.',
      );
    }
  }

  Future<void> stop() async {
    final live =
        state.phase == RecorderPhase.recording ||
        state.phase == RecorderPhase.paused;
    if (!live || state.busy) return;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final path = await _recorder.stop();
      _clock.stop();
      _enterReview(path ?? state.audioPath);
    } catch (_) {
      _clock.stop();
      state = state.copyWith(
        busy: false,
        error: 'Could not stop the recording.',
      );
    }
  }

  /// Drops the take and returns to the consent screen. The audio file is deleted.
  Future<void> discard() async {
    if (state.phase != RecorderPhase.review) return;
    final path = state.audioPath;
    _clock.stop();
    _pending?.discarded = true;
    _pending = null;
    if (path != null) {
      await _paths.deleteIfPresent(path);
    }
    state = RecorderState(template: state.template);
  }

  /// Saves notes on this device after the audio file is already closed.
  ///
  /// Returns null when the take is not in review, or when the store rejects
  /// the row. A rejected row stays on the review screen.
  Future<CapturedMeeting?> keep({
    required String title,
    required String summary,
    required String decisionsText,
    required String actionsText,
    required String transcriptText,
    String pointsText = '',
  }) async {
    if (state.phase != RecorderPhase.review || state.busy) return null;
    final pending = _pending;
    final typed = transcriptText.trim().isNotEmpty;
    if (pending != null) pending.typed = typed;
    final capturedAt = _now();
    final id =
        _idFactory?.call() ?? 'local-${capturedAt.microsecondsSinceEpoch}';
    if (pending != null) pending.keptId = id;
    final trimmedTitle = title.trim().isEmpty
        ? '${state.template.label} · ${_dateLabel(capturedAt)}'
        : title.trim();
    final decisions = _lines(decisionsText);
    final actionLines = _lines(actionsText);
    final transcript = typed
        ? _segments(id, transcriptText)
        : _fromDraft(id, state.draft);
    final meeting = CapturedMeeting(
      id: id,
      title: trimmedTitle,
      template: state.template,
      capturedAt: capturedAt,
      duration: state.elapsed,
      audioPath: state.audioPath,
      notes: MeetingNotes(
        id: '$id-notes',
        meetingId: id,
        summary: summary.trim().isEmpty ? null : summary.trim(),
        keyDecisions: decisions,
        keyPoints: _lines(pointsText),
        topics: [state.template.label],
      ),
      transcript: transcript,
      transcriptNotice: typed ? null : state.transcriptNotice,
      actions: [
        for (var i = 0; i < actionLines.length; i++)
          ActionItem(
            id: '$id-action-$i',
            meetingId: id,
            description: actionLines[i],
          ),
      ],
    );
    state = state.copyWith(busy: true, clearError: true);
    try {
      await _memory.add(meeting);
      if (pending != null &&
          pending.result != null &&
          !pending.applied &&
          !pending.discarded) {
        await _applyTranscript(pending);
      }
    } catch (_) {
      if (pending != null && pending.keptId == id) pending.keptId = null;
      state = state.copyWith(
        busy: false,
        error: 'The note was not kept. Try again.',
      );
      return null;
    }
    state = RecorderState(template: state.template);
    return meeting;
  }

  /// Another app took the microphone. Pause when resume is possible.
  /// Otherwise stop into review and keep the partial file.
  Future<void> onMicInterrupted() async {
    if (state.phase != RecorderPhase.recording || state.busy) return;
    if (_recorder.canResumeAfterInterruption) {
      await pause();
      if (state.phase == RecorderPhase.paused) {
        state = state.copyWith(
          error: 'Paused because another app took the microphone.',
        );
      } else {
        await _stopIntoReview(
          'Recording stopped because the microphone is no longer available. '
          'The audio so far was kept.',
        );
      }
      return;
    }
    await _stopIntoReview(
      'Recording stopped because the microphone is no longer available. '
      'The audio so far was kept.',
    );
  }

  /// Permission was removed. Stop, keep the partial file, and explain it.
  Future<void> onPermissionRevoked() {
    return _stopIntoReview(
      'Microphone permission was turned off. The audio so far was kept.',
    );
  }

  /// The file can no longer grow. Stop, keep the partial file, and explain it.
  Future<void> onDiskFull() {
    return _stopIntoReview(
      'The device is out of space. The audio so far was kept.',
    );
  }

  /// The app left the screen. Keep going only when a system indicator is
  /// still visible. Otherwise stop and say so. Never record invisibly.
  Future<void> onBackgrounded() async {
    if (!state.isLive || state.busy) return;
    if (_recorder.keepsIndicatorWhenBackgrounded) return;
    await _stopIntoReview(
      'Recording stopped because Nimiteim left the screen. '
      'The audio so far was kept.',
    );
  }

  Future<void> _onIncident(RecordingIncident incident) {
    return switch (incident) {
      RecordingIncident.micInterrupted => onMicInterrupted(),
      RecordingIncident.permissionRevoked => onPermissionRevoked(),
      RecordingIncident.diskFull => onDiskFull(),
    };
  }

  Future<void> _stopIntoReview(String explanation) async {
    if (!state.isLive) return;
    final path = state.audioPath;
    state = state.copyWith(busy: true, clearError: true);
    String? stopped;
    try {
      stopped = await _recorder.stop();
    } catch (_) {
      stopped = path;
    }
    _clock.stop();
    _enterReview(stopped ?? path, error: explanation);
  }

  void _enterReview(String? path, {String? error}) {
    final pending = path == null ? null : _PendingTake(path);
    _pending = pending;
    state = state.copyWith(
      phase: RecorderPhase.review,
      audioPath: path,
      busy: false,
      transcribing: path != null,
      draft: const [],
      clearTranscriptNotice: true,
      clearNoteDraft: true,
      clearDraftNotice: true,
      error: error,
      clearError: error == null,
    );
    if (pending != null) {
      unawaited(_transcribe(pending));
    }
  }

  Future<void> _transcribe(_PendingTake pending) async {
    final result = await _transcriber.transcribe(pending.path);
    pending.result = result;
    if (!mounted || pending.discarded) return;
    if (identical(_pending, pending) && state.phase == RecorderPhase.review) {
      final noteDraft = result.lines.isEmpty
          ? null
          : await _drafter.draft(state.template, [
              for (final line in result.lines) line.text,
            ]);
      if (!mounted || pending.discarded) return;
      if (identical(_pending, pending) && state.phase == RecorderPhase.review) {
        state = state.copyWith(
          transcribing: false,
          draft: result.lines,
          transcriptNotice: result.notice,
          clearTranscriptNotice: result.notice == null,
          noteDraft: noteDraft,
          clearDraftNotice: true,
        );
      }
    }
    if (pending.keptId != null && !pending.applied) {
      await _applyTranscript(pending);
    }
  }

  Future<void> _applyTranscript(_PendingTake pending) async {
    final id = pending.keptId;
    final result = pending.result;
    if (id == null || result == null || pending.applied || pending.discarded) {
      return;
    }
    if (pending.typed) {
      pending.applied = true;
      return;
    }
    if (_memory.byId(id) == null) return;
    pending.applied = true;
    if (result.lines.isNotEmpty) {
      await _memory.updateTranscript(
        id,
        transcript: _fromDraft(id, result.lines),
      );
    }
    if (result.notice != null) {
      await _memory.updateTranscript(id, notice: result.notice);
    }
  }

  /// Fills the shape from [lines] on this device. Does not construct a
  /// network drafter.
  Future<void> draftOnDevice(List<String> lines) async {
    if (state.phase != RecorderPhase.review) return;
    final draft = await _drafter.draft(state.template, lines);
    if (!mounted || state.phase != RecorderPhase.review) return;
    state = state.copyWith(noteDraft: draft, clearDraftNotice: true);
  }

  /// Constructs the network drafter and runs it. Until this is called, that
  /// drafter does not exist.
  Future<void> draftWithNetwork(List<String> lines) async {
    if (state.phase != RecorderPhase.review || state.busy) return;
    final drafter = _networkDrafter();
    state = state.copyWith(busy: true, clearError: true);
    try {
      final draft = await drafter.draft(state.template, lines);
      if (!mounted) return;
      state = state.copyWith(
        busy: false,
        noteDraft: draft,
        draftNotice: draft.notice,
        clearDraftNotice: draft.notice == null,
      );
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(busy: false, draftNotice: NoteDraft.nothingSent);
    }
  }

  void _onTick() {
    if (state.phase != RecorderPhase.recording) return;
    if (!_recorder.isCapturing) return;
    state = state.copyWith(elapsed: state.elapsed + const Duration(seconds: 1));
  }

  @override
  void dispose() {
    _incidents.cancel();
    _clock.stop();
    super.dispose();
  }
}

final audioRecorderServiceProvider = Provider<AudioRecorderService>((ref) {
  return RecordAudioRecorderService();
});

final recordingPathProvider = Provider<RecordingPathProvider>((ref) {
  return AppRecordingPathProvider();
});

final transcriberProvider = Provider<Transcriber>((ref) {
  return OnDeviceTranscriber();
});

NoteDrafter _unavailableNetworkDrafter() {
  return const NetworkNoteDrafter(send: unavailableNetworkDraft);
}

final recorderControllerProvider =
    StateNotifierProvider<RecorderController, RecorderState>((ref) {
      return RecorderController(
        recorder: ref.watch(audioRecorderServiceProvider),
        paths: ref.watch(recordingPathProvider),
        memory: ref.watch(meetingMemoryProvider.notifier),
        transcriber: ref.watch(transcriberProvider),
      );
    });

List<String> _lines(String raw) {
  return raw
      .split(RegExp(r'\r?\n'))
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
}

List<TranscriptSegment> _segments(String meetingId, String raw) {
  final lines = _lines(raw);
  final speaker = RegExp(r'^([^:]{1,40}):\s*(.+)$');
  final segments = <TranscriptSegment>[];
  for (var i = 0; i < lines.length; i++) {
    final match = speaker.firstMatch(lines[i]);
    segments.add(
      TranscriptSegment(
        id: '$meetingId-seg-$i',
        meetingId: meetingId,
        text: match?.group(2) ?? lines[i],
        speakerLabel: match?.group(1)?.trim(),
      ),
    );
  }
  return segments;
}

List<TranscriptSegment> _fromDraft(
  String meetingId,
  List<TimedUtterance> lines,
) {
  return [
    for (var i = 0; i < lines.length; i++)
      TranscriptSegment(
        id: '$meetingId-seg-$i',
        meetingId: meetingId,
        text: lines[i].text.trim(),
        speakerLabel: 'Speaker',
        startMs: lines[i].startMs,
        endMs: lines[i].endMs,
      ),
  ];
}

class _PendingTake {
  _PendingTake(this.path);

  final String path;
  String? keptId;
  bool typed = false;
  bool discarded = false;
  bool applied = false;
  TranscriptResult? result;
}

String _dateLabel(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/intelligence/note_draft.dart';
import '../../../core/intelligence/note_template.dart';
import '../application/recorder_controller.dart';

/// In-person recorder. The microphone starts only after an explicit tap, a
/// Recording indicator stays on screen while it is live, and the file stays
/// on the device.
class RecorderPage extends ConsumerStatefulWidget {
  const RecorderPage({super.key});

  @override
  ConsumerState<RecorderPage> createState() => _RecorderPageState();
}

class _RecorderPageState extends ConsumerState<RecorderPage>
    with WidgetsBindingObserver {
  final _title = TextEditingController();
  final _fields = List.generate(3, (_) => TextEditingController());
  final _transcript = TextEditingController();
  final _edited = <int>{};
  var _applyingDraft = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _title.dispose();
    for (final field in _fields) {
      field.dispose();
    }
    _transcript.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      ref.read(recorderControllerProvider.notifier).onBackgrounded();
    }
  }

  void _clearNotes() {
    _title.clear();
    for (final field in _fields) {
      field.clear();
    }
    _transcript.clear();
    _edited.clear();
  }

  void _applyDraft(NoteDraft? draft) {
    if (draft == null || !draft.hasText) return;
    final specs = fieldsFor(draft.template);
    _applyingDraft = true;
    for (var i = 0; i < specs.length && i < _fields.length; i++) {
      if (_edited.contains(i)) continue;
      final text = draft.textFor(specs[i].name);
      if (text.isEmpty) continue;
      _fields[i].text = text;
    }
    _applyingDraft = false;
  }

  List<String> _transcriptLines(RecorderState state) {
    final typed = _transcript.text.trim();
    if (typed.isNotEmpty) {
      return typed.split(RegExp(r'\r?\n'));
    }
    return [for (final line in state.draft) line.text];
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(recorderControllerProvider);
    final controller = ref.read(recorderControllerProvider.notifier);
    ref.listen(recorderControllerProvider, (previous, next) {
      if (next.noteDraft == null ||
          identical(previous?.noteDraft, next.noteDraft)) {
        return;
      }
      _applyDraft(next.noteDraft);
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(_titleFor(state.phase)),
        actions: [
          if (state.isLive)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: _RecordingBadge(
                  paused: state.phase == RecorderPhase.paused,
                ),
              ),
            ),
        ],
      ),
      body: switch (state.phase) {
        RecorderPhase.consent => _ConsentBody(
          state: state,
          onTemplate: controller.setTemplate,
          onStart: controller.start,
        ),
        RecorderPhase.recording || RecorderPhase.paused => _LiveBody(
          state: state,
          onPause: controller.pause,
          onResume: controller.resume,
          onStop: controller.stop,
        ),
        RecorderPhase.review => _ReviewBody(
          state: state,
          title: _title,
          fields: _fields,
          edited: _edited,
          applyingDraft: () => _applyingDraft,
          transcript: _transcript,
          onDraftTyped: () {
            unawaited(controller.draftOnDevice(_transcriptLines(state)));
          },
          onNetwork: () {
            unawaited(controller.draftWithNetwork(_transcriptLines(state)));
          },
          onKeep: () async {
            final kept = keepFields(state.template, [
              for (final field in _fields) field.text,
            ]);
            final meeting = await controller.keep(
              title: _title.text,
              summary: kept.summary,
              decisionsText: kept.decisionsText,
              actionsText: kept.actionsText,
              pointsText: kept.pointsText,
              transcriptText: _transcript.text,
            );
            if (meeting == null || !context.mounted) return;
            _clearNotes();
            final router = GoRouter.maybeOf(context);
            if (router != null) {
              router.go(NimiteimRoutes.meetingDetailFor(meeting.id));
            }
          },
          onDiscard: () async {
            await controller.discard();
            _clearNotes();
          },
        ),
      },
    );
  }

  String _titleFor(RecorderPhase phase) => switch (phase) {
    RecorderPhase.consent => 'Record conversation',
    RecorderPhase.recording => 'Recording',
    RecorderPhase.paused => 'Paused',
    RecorderPhase.review => 'Keep this conversation',
  };
}

class _RecordingBadge extends StatelessWidget {
  const _RecordingBadge({this.paused = false});

  final bool paused;

  @override
  Widget build(BuildContext context) {
    final label = paused ? 'Paused' : 'Recording';
    return Semantics(
      label: paused ? 'Recording paused' : 'Recording in progress',
      liveRegion: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _RecordingDot(),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: NimiteimTheme.recording,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecordingDot extends StatelessWidget {
  const _RecordingDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: const BoxDecoration(
        color: NimiteimTheme.recording,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _ConsentBody extends StatelessWidget {
  const _ConsentBody({
    required this.state,
    required this.onTemplate,
    required this.onStart,
  });

  final RecorderState state;
  final ValueChanged<NoteTemplate> onTemplate;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text(
          'Nimiteim uses the microphone only after you start, and only while '
          'this screen shows Recording. The audio file stays on this device. '
          'Nothing is uploaded, and no bot joins a call.',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        const SizedBox(height: 24),
        Text(
          'Note shape',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final template in NoteTemplate.values)
              ChoiceChip(
                label: Text(template.label),
                selected: state.template == template,
                onSelected: state.busy ? null : (_) => onTemplate(template),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          state.template.blurb,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (state.error != null) ...[
          const SizedBox(height: 16),
          Text(state.error!, style: TextStyle(color: scheme.error)),
        ],
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: state.busy ? null : onStart,
          icon: const Icon(Icons.mic),
          label: const Text('Start recording'),
        ),
      ],
    );
  }
}

class _LiveBody extends StatelessWidget {
  const _LiveBody({
    required this.state,
    required this.onPause,
    required this.onResume,
    required this.onStop,
  });

  final RecorderState state;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final paused = state.phase == RecorderPhase.paused;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RecordingBadge(paused: paused),
          const SizedBox(height: 28),
          Text(
            state.formattedElapsed,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displayMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            paused ? 'Paused · ${state.template.label}' : state.template.label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Spacer(),
          if (state.error != null) ...[
            Text(
              state.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: state.busy ? null : (paused ? onResume : onPause),
                  child: Text(paused ? 'Resume' : 'Pause'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: state.busy ? null : onStop,
                  child: const Text('Stop'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewBody extends StatelessWidget {
  const _ReviewBody({
    required this.state,
    required this.title,
    required this.fields,
    required this.edited,
    required this.applyingDraft,
    required this.transcript,
    required this.onDraftTyped,
    required this.onNetwork,
    required this.onKeep,
    required this.onDiscard,
  });

  final RecorderState state;
  final TextEditingController title;
  final List<TextEditingController> fields;
  final Set<int> edited;
  final bool Function() applyingDraft;
  final TextEditingController transcript;
  final VoidCallback onDraftTyped;
  final VoidCallback onNetwork;
  final Future<void> Function() onKeep;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Text(
          '${state.template.label} · ${state.formattedElapsed}. The audio stays '
          'on this device. These notes are what Ask and the pre-meeting brief use.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        TextField(
          controller: title,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Title',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        for (var i = 0; i < fieldsFor(state.template).length; i++) ...[
          TextField(
            controller: fields[i],
            minLines: i == 0 ? 3 : 2,
            maxLines: i == 0 ? 6 : 5,
            onChanged: (_) {
              if (applyingDraft()) return;
              edited.add(i);
            },
            decoration: InputDecoration(
              labelText: fieldsFor(state.template)[i].name,
              hintText: 'You can edit this',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (state.noteDraft?.hasText == true)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              'Filled on this device from the transcript. Edit any field before you keep it.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        if (state.transcribing) ...[
          const SizedBox(height: 16),
          const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Text(
            'Transcribing on this device',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
        if (state.transcriptNotice != null) ...[
          const SizedBox(height: 12),
          Text(state.transcriptNotice!),
        ],
        if (state.draft.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final line in state.draft)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Speaker  ${line.text}'),
            ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: transcript,
          minLines: 3,
          maxLines: 8,
          onEditingComplete: onDraftTyped,
          decoration: const InputDecoration(
            labelText: 'Transcript (optional)',
            hintText: 'Ada: We should ship on Friday',
            border: OutlineInputBorder(),
            alignLabelWithHint: true,
          ),
        ),
        if (state.draftNotice != null) ...[
          const SizedBox(height: 12),
          Text(state.draftNotice!),
        ],
        const SizedBox(height: 8),
        TextButton(
          onPressed: state.busy ? null : onNetwork,
          child: const Text(
            'Fill with the network. This sends the transcript off this device.',
          ),
        ),
        if (state.error != null) ...[
          const SizedBox(height: 16),
          Text(
            state.error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 20),
        FilledButton(
          onPressed: state.busy ? null : () => unawaited(onKeep()),
          child: const Text('Keep on this device'),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: onDiscard, child: const Text('Discard')),
      ],
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/intelligence/meeting_ask.dart';
import '../../../core/intelligence/meeting_markdown.dart';
import '../../../core/intelligence/replay.dart';
import '../../../core/intelligence/speaker_names.dart';
import '../../../core/models/transcript_segment.dart';
import '../data/local_clip_player.dart';
import '../data/meeting_replay.dart';
import '../data/note_share.dart';
import '../../../shared/formatting/formatting.dart';
import '../../../shared/widgets/widgets.dart';
import '../../memory/application/meeting_memory.dart';
import '../../memory/presentation/follow_up_panel.dart';
import '../../memory/presentation/meeting_ask_box.dart';
import '../../memory/presentation/workflow_panel.dart';

/// Detail for a conversation that was kept on this device.
class LocalMeetingView extends ConsumerStatefulWidget {
  const LocalMeetingView({super.key, required this.meeting, this.segmentId});

  final CapturedMeeting meeting;

  /// Transcript line to reveal, when the person opened this meeting from Ask.
  final String? segmentId;

  @override
  ConsumerState<LocalMeetingView> createState() => _LocalMeetingViewState();
}

class _LocalMeetingViewState extends ConsumerState<LocalMeetingView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _quotedLine = GlobalKey();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.segmentId == null ? 0 : 1,
    );
    if (widget.segmentId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _reveal();
        _seekToQuote(widget.segmentId);
      });
    }
  }

  Future<void> _seekToQuote(String? segmentId) async {
    if (segmentId == null) return;
    TranscriptSegment? segment;
    for (final line in widget.meeting.transcript) {
      if (line.id == segmentId) segment = line;
    }
    if (segment == null) return;
    final cue = replayFromAskHit(
      audioPath: widget.meeting.audioPath,
      hit: MeetingAskHit(
        meetingId: widget.meeting.id,
        meetingTitle: widget.meeting.title,
        quote: segment.text,
        source: segment.speakerLabel?.trim().isNotEmpty == true
            ? segment.speakerLabel!.trim()
            : 'Transcript',
        startMs: segment.startMs,
        segmentId: segment.id,
      ),
    );
    if (cue == null) return;
    try {
      await ref.read(meetingReplayProvider).playFrom(cue);
    } catch (_) {
      // The file stays on the device. A missing file does not upload it.
    }
  }

  void _reveal({int attempt = 0}) {
    final target = _quotedLine.currentContext;
    if (target == null) {
      if (attempt < 4) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _reveal(attempt: attempt + 1),
        );
      }
      return;
    }
    Scrollable.ensureVisible(
      target,
      alignment: 0.1,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final meeting = widget.meeting;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Meeting'),
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(text: 'Summary'),
            Tab(text: 'Transcript'),
            Tab(text: 'Actions'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _Summary(meeting: meeting),
          _Transcript(
            meeting: meeting,
            ref: ref,
            segmentId: widget.segmentId,
            quotedLine: _quotedLine,
          ),
          _Actions(meeting: meeting),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.meeting});

  final CapturedMeeting meeting;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final summary = meeting.notes.summary;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        Text(
          meeting.title,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          [
            meeting.template.label,
            NimiteimFormatting.dayAndTime(meeting.capturedAt),
            meeting.formattedDuration,
            'On this device',
          ].join(' · '),
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        _ExportNote(meeting: meeting),
        const SizedBox(height: 16),
        Text(
          summary == null || summary.isEmpty
              ? 'No summary was written for this conversation.'
              : summary,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        if (meeting.notes.keyPoints.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Points',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          for (final point in meeting.notes.keyPoints)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('· $point'),
            ),
        ],
        if (meeting.notes.keyDecisions.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Decisions',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          for (final decision in meeting.notes.keyDecisions)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text('· $decision'),
            ),
        ],
        const SizedBox(height: 24),
        FollowUpPanel(meeting: meeting),
        const SizedBox(height: 24),
        WorkflowPanel(meeting: meeting),
        const SizedBox(height: 24),
        MeetingAskBox(meetings: [meeting], label: 'Ask this meeting'),
      ],
    );
  }
}

class _ExportNote extends ConsumerWidget {
  const _ExportNote({required this.meeting});

  final CapturedMeeting meeting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton(
        onPressed: () async {
          final markdown = renderMeetingMarkdown(meeting);
          await ref
              .read(noteShareProvider)
              .share(markdown, title: meeting.title);
        },
        child: const Text('Export note'),
      ),
    );
  }
}

class _Transcript extends StatelessWidget {
  const _Transcript({
    required this.meeting,
    required this.ref,
    required this.segmentId,
    required this.quotedLine,
  });

  final CapturedMeeting meeting;
  final WidgetRef ref;
  final String? segmentId;
  final GlobalKey quotedLine;

  @override
  Widget build(BuildContext context) {
    if (meeting.transcript.isEmpty) {
      final notice = meeting.transcriptNotice;
      return EmptyStateView(
        icon: Icons.notes_outlined,
        title: 'No transcript lines',
        message:
            notice ??
            'Lines you paste when you keep a recording show up here, and Ask '
                'can quote them.',
      );
    }
    final groups = groupSpeakers(meeting.transcript);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final group in groups) ...[
            _SpeakerHeading(meeting: meeting, group: group, ref: ref),
            const SizedBox(height: 8),
          ],
          for (final segment in meeting.transcript) ...[
            _EditableLine(
              key: segment.id == segmentId ? quotedLine : ValueKey(segment.id),
              segment: segment,
              highlighted: segment.id == segmentId,
              onPlay: segment.startMs == null
                  ? null
                  : () => _playLine(ref, meeting, segment),
              onCommit: (text) {
                final lines = [
                  for (final line in meeting.transcript)
                    if (line.id == segment.id)
                      line.copyWith(text: text)
                    else
                      line,
                ];
                unawaited(
                  ref
                      .read(meetingMemoryProvider.notifier)
                      .updateTranscript(meeting.id, transcript: lines),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

Future<void> _playLine(
  WidgetRef ref,
  CapturedMeeting meeting,
  TranscriptSegment segment,
) async {
  final cue = replayFromAskHit(
    audioPath: meeting.audioPath,
    hit: MeetingAskHit(
      meetingId: meeting.id,
      meetingTitle: meeting.title,
      quote: segment.text,
      source: 'Transcript',
      startMs: segment.startMs,
      segmentId: segment.id,
    ),
  );
  if (cue == null) return;
  try {
    await ref.read(meetingReplayProvider).playFrom(cue);
  } catch (_) {}
}

class _SpeakerHeading extends StatelessWidget {
  const _SpeakerHeading({
    required this.meeting,
    required this.group,
    required this.ref,
  });

  final CapturedMeeting meeting;
  final SpeakerGroup group;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    final clip = clipForSpeaker(
      audioPath: meeting.audioPath,
      segments: group.segments,
    );
    return Row(
      children: [
        Expanded(
          child: Text(
            group.label,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        TextButton(
          onPressed: () => _rename(context),
          child: Text('Rename ${group.label}'),
        ),
        if (clip != null)
          TextButton(
            onPressed: () async {
              try {
                await ref.read(localClipPlayerProvider).play(clip);
              } catch (_) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'The clip stays in the recording on this device.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Play'),
          ),
      ],
    );
  }

  Future<void> _rename(BuildContext context) async {
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => _SpeakerNameDialog(initial: group.label),
    );
    final name = saved?.trim() ?? '';
    if (name.isEmpty || name == group.label) return;
    await ref
        .read(meetingMemoryProvider.notifier)
        .renameSpeaker(
          meetingId: meeting.id,
          speakerKey: group.speakerKey,
          name: name,
        );
  }
}

class _SpeakerNameDialog extends StatefulWidget {
  const _SpeakerNameDialog({required this.initial});

  final String initial;

  @override
  State<_SpeakerNameDialog> createState() => _SpeakerNameDialogState();
}

class _SpeakerNameDialogState extends State<_SpeakerNameDialog> {
  late final TextEditingController _field = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Speaker name'),
      content: TextField(
        controller: _field,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _field.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _EditableLine extends StatefulWidget {
  const _EditableLine({
    super.key,
    required this.segment,
    required this.onCommit,
    this.onPlay,
    this.highlighted = false,
  });

  final TranscriptSegment segment;
  final ValueChanged<String> onCommit;
  final VoidCallback? onPlay;
  final bool highlighted;

  @override
  State<_EditableLine> createState() => _EditableLineState();
}

class _EditableLineState extends State<_EditableLine> {
  late final TextEditingController _text = TextEditingController(
    text: widget.segment.text,
  );

  @override
  void didUpdateWidget(_EditableLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.segment.text != widget.segment.text &&
        _text.text != widget.segment.text) {
      _text.text = widget.segment.text;
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _commit() {
    final text = _text.text.trim();
    if (text.isEmpty || text == widget.segment.text) return;
    widget.onCommit(text);
  }

  @override
  Widget build(BuildContext context) {
    final speaker = widget.segment.speakerLabel;
    final time = widget.segment.formattedStart;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: widget.highlighted
            ? Theme.of(context).colorScheme.secondaryContainer
            : null,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: EdgeInsets.all(widget.highlighted ? 8 : 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (speaker != null && speaker.isNotEmpty)
              Text(
                time.isEmpty ? speaker : '$speaker · $time',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
              ),
            if (widget.onPlay != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: widget.onPlay,
                  child: const Text('Play from here'),
                ),
              ),
            TextField(
              controller: _text,
              minLines: 1,
              maxLines: 4,
              onEditingComplete: _commit,
              onTapOutside: (_) => _commit(),
              decoration: const InputDecoration(border: InputBorder.none),
            ),
          ],
        ),
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.meeting});

  final CapturedMeeting meeting;

  @override
  Widget build(BuildContext context) {
    if (meeting.actions.isEmpty) {
      return const EmptyStateView(
        icon: Icons.task_alt,
        title: 'No action items yet',
        message: 'Add one action per line when you keep the recording.',
      );
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        for (final action in meeting.actions)
          ListTile(
            leading: Icon(
              action.isCompleted
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked,
            ),
            title: Text(action.description),
            subtitle: Text(action.status.label),
          ),
      ],
    );
  }
}

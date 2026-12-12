import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/models/transcript_segment.dart';
import '../../../shared/formatting/formatting.dart';
import '../../../shared/widgets/widgets.dart';
import '../../memory/application/meeting_memory.dart';
import '../../memory/presentation/meeting_ask_box.dart';

/// Detail for a conversation that was kept on this device.
class LocalMeetingView extends ConsumerWidget {
  const LocalMeetingView({super.key, required this.meeting});

  final CapturedMeeting meeting;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Meeting'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Summary'),
              Tab(text: 'Transcript'),
              Tab(text: 'Actions'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _Summary(meeting: meeting),
            _Transcript(meeting: meeting, ref: ref),
            _Actions(meeting: meeting),
          ],
        ),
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
        MeetingAskBox(meetings: [meeting], label: 'Ask this meeting'),
      ],
    );
  }
}

class _Transcript extends StatelessWidget {
  const _Transcript({required this.meeting, required this.ref});

  final CapturedMeeting meeting;
  final WidgetRef ref;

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
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      itemCount: meeting.transcript.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final segment = meeting.transcript[index];
        return _EditableLine(
          key: ValueKey(segment.id),
          segment: segment,
          onCommit: (text) {
            final lines = [
              for (final line in meeting.transcript)
                if (line.id == segment.id) line.copyWith(text: text) else line,
            ];
            unawaited(
              ref
                  .read(meetingMemoryProvider.notifier)
                  .updateTranscript(meeting.id, transcript: lines),
            );
          },
        );
      },
    );
  }
}

class _EditableLine extends StatefulWidget {
  const _EditableLine({
    super.key,
    required this.segment,
    required this.onCommit,
  });

  final TranscriptSegment segment;
  final ValueChanged<String> onCommit;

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (speaker != null && speaker.isNotEmpty)
          Text(
            speaker,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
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

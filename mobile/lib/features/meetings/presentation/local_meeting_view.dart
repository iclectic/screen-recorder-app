import 'package:flutter/material.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../shared/formatting/formatting.dart';
import '../../../shared/widgets/widgets.dart';
import '../../memory/presentation/meeting_ask_box.dart';

/// Detail for a conversation that was kept on this device.
class LocalMeetingView extends StatelessWidget {
  const LocalMeetingView({super.key, required this.meeting});

  final CapturedMeeting meeting;

  @override
  Widget build(BuildContext context) {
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
            _Transcript(meeting: meeting),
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
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          [
            meeting.template.label,
            NimiteimFormatting.dayAndTime(meeting.capturedAt),
            meeting.formattedDuration,
            'On this device',
          ].join(' · '),
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        Text(
          summary == null || summary.isEmpty
              ? 'No summary was written for this conversation.'
              : summary,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
        if (meeting.notes.keyDecisions.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Decisions',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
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
  const _Transcript({required this.meeting});

  final CapturedMeeting meeting;

  @override
  Widget build(BuildContext context) {
    if (meeting.transcript.isEmpty) {
      return const EmptyStateView(
        icon: Icons.notes_outlined,
        title: 'No transcript lines',
        message:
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
        final speaker = segment.speakerLabel;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (speaker != null && speaker.isNotEmpty)
              Text(
                speaker,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            Text(segment.text),
          ],
        );
      },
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

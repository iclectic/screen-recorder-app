import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/intelligence/meeting_brief.dart';
import '../application/meeting_memory.dart';
import 'meeting_ask_box.dart';

/// Pre-meeting brief, on-device meetings, and ask-across-meetings.
class MemoryHomeSection extends ConsumerWidget {
  const MemoryHomeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meetings = ref.watch(meetingMemoryProvider);
    final brief = buildMeetingBrief(meetings);
    if (meetings.isEmpty) {
      return Text(
        'Nothing is kept on this device yet.',
        style: Theme.of(context).textTheme.bodyLarge,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PrepareCard(brief: brief),
        const SizedBox(height: 24),
        MeetingAskBox(meetings: meetings, label: 'Ask your meetings'),
        const SizedBox(height: 24),
        Text(
          'On this device',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        for (final meeting in meetings) _DeviceTile(meeting: meeting),
      ],
    );
  }
}

class _PrepareCard extends StatelessWidget {
  const _PrepareCard({required this.brief});

  final MeetingBrief brief;

  @override
  Widget build(BuildContext context) {
    if (brief.isEmpty) {
      return Text(
        'Nothing open from the notes on this device.',
        style: Theme.of(context).textTheme.bodyLarge,
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Before you go in',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            if (brief.openActions.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Open actions',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              for (final action in brief.openActions)
                _BriefLineTile(line: action),
            ],
            if (brief.recentDecisions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Recent decisions',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 4),
              for (final decision in brief.recentDecisions)
                _BriefLineTile(line: decision),
            ],
          ],
        ),
      ),
    );
  }
}

class _BriefLineTile extends StatelessWidget {
  const _BriefLineTile({required this.line});

  final BriefLine line;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.go(NimiteimRoutes.meetingDetailFor(line.meetingId)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text('· ${line.text} · ${line.meetingTitle}'),
      ),
    );
  }
}

class _DeviceTile extends StatelessWidget {
  const _DeviceTile({required this.meeting});

  final CapturedMeeting meeting;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          leading: const Icon(Icons.smartphone),
          title: Text(meeting.title),
          subtitle: Text(
            '${meeting.template.label} · ${meeting.formattedDuration} · on this device',
          ),
          onTap: () => context.go(NimiteimRoutes.meetingDetailFor(meeting.id)),
        ),
      ),
    );
  }
}

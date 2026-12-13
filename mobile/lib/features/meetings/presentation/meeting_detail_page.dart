import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/models/meeting.dart';
import '../../../shared/formatting/formatting.dart';
import '../../../shared/widgets/widgets.dart';
import '../../memory/application/meeting_memory.dart';
import '../application/meetings_controller.dart';
import 'local_meeting_view.dart';

/// Meeting detail with Summary / Transcript / Actions tabs.
///
/// A conversation kept on this device renders its notes, transcript lines, and
/// actions. A cloud meeting still shows the processing shell until transcription
/// is connected.
class MeetingDetailPage extends ConsumerWidget {
  const MeetingDetailPage({super.key, required this.meetingId, this.segmentId});

  final String meetingId;

  /// Transcript line to open, when Ask sent the person here.
  final String? segmentId;

  CapturedMeeting? _captured(List<CapturedMeeting> meetings) {
    for (final meeting in meetings) {
      if (meeting.id == meetingId) return meeting;
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captured = _captured(ref.watch(meetingMemoryProvider));
    if (captured != null) {
      return LocalMeetingView(meeting: captured, segmentId: segmentId);
    }

    final meetingAsync = ref.watch(meetingByIdProvider(meetingId));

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
        body: meetingAsync.when(
          data: (meeting) => TabBarView(
            children: [
              _SummaryTab(meeting: meeting),
              _TranscriptTab(meeting: meeting),
              _ActionsTab(meeting: meeting),
            ],
          ),
          loading: () => const LoadingView(message: 'Loading meeting...'),
          error: (error, _) => ErrorView(
            message: error.toString().replaceFirst('ApiException', '').trim(),
            onRetry: () => ref.invalidate(meetingByIdProvider(meetingId)),
          ),
        ),
      ),
    );
  }
}

class _MeetingHeader extends StatelessWidget {
  const _MeetingHeader({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    final date = meeting.startedAt ?? meeting.createdAt;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
              meeting.type.label,
              if (date != null) NimiteimFormatting.dayAndTime(date),
              if (meeting.formattedDuration.isNotEmpty)
                meeting.formattedDuration,
            ].join(' · '),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryTab extends StatelessWidget {
  const _SummaryTab({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      children: [
        _MeetingHeader(meeting: meeting),
        const SizedBox(height: 16),
        if (meeting.status.isInProgress)
          _ProcessingNotice(status: meeting.status)
        else if (meeting.status == MeetingStatus.completed)
          _PlaceholderSection(
            icon: Icons.summarize_outlined,
            title: 'Summary coming soon',
            message:
                'AI-generated summaries, key points, and decisions will appear '
                'here once meeting processing is connected.',
          )
        else
          _PlaceholderSection(
            icon: Icons.description_outlined,
            title: 'No summary yet',
            message: 'This meeting has not been processed yet.',
          ),
      ],
    );
  }
}

class _TranscriptTab extends StatelessWidget {
  const _TranscriptTab({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      children: [
        _PlaceholderSection(
          icon: Icons.chat_outlined,
          title: 'Transcript coming soon',
          message:
              'The full transcript with speaker labels and timestamps will '
              'appear here once transcription is connected.',
        ),
      ],
    );
  }
}

class _ActionsTab extends StatelessWidget {
  const _ActionsTab({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      children: [
        EmptyStateView(
          icon: Icons.task_alt,
          title: 'No action items yet',
          message:
              'Action items extracted from this meeting will appear here once '
              'meeting processing is connected.',
        ),
      ],
    );
  }
}

class _ProcessingNotice extends StatelessWidget {
  const _ProcessingNotice({required this.status});
  final MeetingStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              'Nimiteim is preparing your meeting notes. You can leave this '
              'screen — we will keep processing.',
              style: TextStyle(color: scheme.onTertiaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlaceholderSection extends StatelessWidget {
  const _PlaceholderSection({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 28, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/models/meeting.dart';
import '../application/meetings_controller.dart';
import '../../../shared/formatting/formatting.dart';
import '../../../shared/widgets/widgets.dart';

/// Nutrivoya meeting history screen.
class MeetingsPage extends ConsumerStatefulWidget {
  const MeetingsPage({super.key});

  @override
  ConsumerState<MeetingsPage> createState() => _MeetingsPageState();
}

class _MeetingsPageState extends ConsumerState<MeetingsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(meetingsControllerProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(meetingsControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Meetings')),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(meetingsControllerProvider.notifier).refresh(),
        child: _Body(state: state, ref: ref),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.state, required this.ref});
  final MeetingsListState state;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case ListStatus.initial:
      case ListStatus.loading:
        return const LoadingView(message: 'Loading meetings...');
      case ListStatus.error:
        return ErrorView(
          message: state.error ?? 'Could not load meetings.',
          onRetry: () =>
              ref.read(meetingsControllerProvider.notifier).refresh(),
        );
      case ListStatus.empty:
        return ListView(
          children: [
            EmptyStateView(
              icon: Icons.mic_none,
              title: 'No meetings yet.',
              message:
                  'Record a conversation or start a meeting with Nutrivoya.',
              action: FilledButton.icon(
                onPressed: () => context.go(NutrivoyaRoutes.record),
                icon: const Icon(Icons.mic),
                label: const Text('Record Conversation'),
              ),
            ),
          ],
        );
      case ListStatus.success:
        return _GroupedList(meetings: state.meetings);
    }
  }
}

class _GroupedList extends StatelessWidget {
  const _GroupedList({required this.meetings});
  final List<Meeting> meetings;

  @override
  Widget build(BuildContext context) {
    // Group by relative day, preserving newest-first order.
    final groups = <String, List<Meeting>>{};
    for (final m in meetings) {
      final date = m.startedAt ?? m.createdAt ?? DateTime.now();
      final key = NutrivoyaFormatting.relativeDay(date);
      groups.putIfAbsent(key, () => []).add(m);
    }

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      children: [
        for (final entry in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Text(
              entry.key,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (final m in entry.value) _MeetingCard(meeting: m),
        ],
      ],
    );
  }
}

class _MeetingCard extends StatelessWidget {
  const _MeetingCard({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.go(NutrivoyaRoutes.meetingDetailFor(meeting.id)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(_typeIcon(meeting.type), color: scheme.primary),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meeting.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _subtitle(meeting),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusChip(status: meeting.status),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _subtitle(Meeting meeting) {
    final parts = <String>[
      meeting.type.label,
      if (meeting.formattedDuration.isNotEmpty) meeting.formattedDuration,
    ];
    return parts.join(' · ');
  }

  IconData _typeIcon(MeetingType type) => switch (type) {
    MeetingType.inPerson => Icons.mic_none,
    MeetingType.conference => Icons.groups,
    MeetingType.voiceMemo => Icons.record_voice_over,
    MeetingType.desktopCapture => Icons.monitor_outlined,
  };
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final MeetingStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = status.isInProgress
        ? scheme.tertiary
        : status == MeetingStatus.failed
        ? scheme.error
        : scheme.outline;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/models/meeting.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/services/providers.dart';
import '../../../features/meetings/application/meetings_controller.dart';
import '../../../features/memory/presentation/memory_home_section.dart';
import '../../../shared/formatting/formatting.dart';
import '../../../shared/widgets/widgets.dart';

/// Nimiteim home screen — the launch pad for recording and meetings.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  void initState() {
    super.initState();
    // Load meetings on first display.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(meetingsControllerProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final meetingsState = ref.watch(meetingsControllerProvider);
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nimiteim'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.go(NimiteimRoutes.settings),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(meetingsControllerProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            _Greeting(user: user),
            const SizedBox(height: 20),
            const _PrimaryActions(),
            const SizedBox(height: 20),
            const MemoryHomeSection(),
            const SizedBox(height: 28),
            _RecentMeetings(state: meetingsState),
          ],
        ),
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.user});
  final UserProfile? user;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final salutation = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';
    final name = (user?.firstName.isNotEmpty ?? false) ? user!.firstName : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name == null ? salutation : '$salutation, $name',
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          NimiteimTheme.tagline,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _PrimaryActions extends StatelessWidget {
  const _PrimaryActions();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => context.go(NimiteimRoutes.conferenceNew),
          icon: const Icon(Icons.groups),
          label: const Text('Start Meeting'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => context.go(NimiteimRoutes.record),
          icon: const Icon(Icons.mic_none),
          label: const Text('Record Conversation'),
        ),
      ],
    );
  }
}

class _RecentMeetings extends ConsumerWidget {
  const _RecentMeetings({required this.state});
  final MeetingsListState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Recent Meetings',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        _RecentBody(
          state: state,
          onRetry: () =>
              ref.read(meetingsControllerProvider.notifier).refresh(),
        ),
      ],
    );
  }
}

class _RecentBody extends StatelessWidget {
  const _RecentBody({required this.state, required this.onRetry});
  final MeetingsListState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    switch (state.status) {
      case ListStatus.initial:
      case ListStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: LoadingView(message: 'Loading your meetings...'),
        );
      case ListStatus.error:
        return ErrorView(
          message: state.error ?? 'Could not load meetings.',
          onRetry: onRetry,
        );
      case ListStatus.empty:
        return EmptyStateView(
          icon: Icons.mic_none,
          title: 'No meetings yet.',
          message: 'Record your first conversation with Nimiteim.',
          action: FilledButton.icon(
            onPressed: () => context.go(NimiteimRoutes.record),
            icon: const Icon(Icons.mic),
            label: const Text('Record Conversation'),
          ),
        );
      case ListStatus.success:
        final recent = state.meetings.take(5).toList();
        return Column(
          children: recent.map((m) => _MeetingTile(meeting: m)).toList(),
        );
    }
  }
}

class _MeetingTile extends StatelessWidget {
  const _MeetingTile({required this.meeting});
  final Meeting meeting;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dateText = meeting.startedAt != null
        ? NimiteimFormatting.relativeDay(meeting.startedAt!)
        : (meeting.createdAt != null
              ? NimiteimFormatting.relativeDay(meeting.createdAt!)
              : '');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.go(NimiteimRoutes.meetingDetailFor(meeting.id)),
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
                        _subtitle(meeting, dateText),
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

  String _subtitle(Meeting meeting, String dateText) {
    final parts = <String>[
      if (dateText.isNotEmpty) dateText,
      if (meeting.formattedDuration.isNotEmpty) meeting.formattedDuration,
      if (meeting.actionItemCount != null && meeting.actionItemCount! > 0)
        '${meeting.actionItemCount} action item${meeting.actionItemCount == 1 ? '' : 's'}',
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

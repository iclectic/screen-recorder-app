import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/intelligence/calendar_brief.dart';
import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/intelligence/consent_note.dart';
import '../../../core/intelligence/meeting_brief.dart';
import '../../../shared/formatting/formatting.dart';
import '../../calendar/application/calendar_controller.dart';
import '../application/meeting_memory.dart';
import 'meeting_ask_box.dart';

/// Pre-meeting brief, on-device meetings, and ask-across-meetings.
class MemoryHomeSection extends ConsumerWidget {
  const MemoryHomeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final meetings = ref.watch(meetingMemoryProvider);
    final calendar = ref.watch(calendarControllerProvider);
    final now = ref.watch(calendarClockProvider)();
    final brief = buildMeetingBrief(meetings);
    final event = calendar.nextEvent;
    final eventBrief = calendar.brief;
    final showingEvent =
        calendar.showsEvent && event != null && eventBrief != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showingEvent)
          _NextEvent(
            event: event,
            brief: eventBrief,
            reminder: calendar.reminder,
            now: now,
          ),
        _CalendarSwitch(
          gate: calendar.gate,
          lead: calendar.lead,
          meetings: meetings,
        ),
        if (!showingEvent) ...[
          if (meetings.isEmpty)
            Text(
              'Nothing is kept on this device yet.',
              style: Theme.of(context).textTheme.bodyLarge,
            )
          else
            _PrepareCard(brief: brief),
        ],
        if (meetings.isNotEmpty) ...[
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
      ],
    );
  }
}

class _CalendarSwitch extends ConsumerWidget {
  const _CalendarSwitch({
    required this.gate,
    required this.lead,
    required this.meetings,
  });

  final CalendarGate gate;
  final Duration lead;
  final List<CapturedMeeting> meetings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (gate != CalendarGate.granted) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () =>
              ref.read(calendarControllerProvider.notifier).turnOn(meetings),
          child: const Text('Use Google Calendar'),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          onPressed: () =>
              ref.read(calendarControllerProvider.notifier).revoke(),
          child: const Text('Turn calendar off'),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final choice in const [
              Duration(minutes: 15),
              Duration(hours: 1),
            ])
              ChoiceChip(
                label: Text(
                  choice.inMinutes == 60 ? '1 hour before' : '15 min before',
                ),
                selected: lead == choice,
                onSelected: (_) => ref
                    .read(calendarControllerProvider.notifier)
                    .chooseLead(choice),
              ),
          ],
        ),
      ],
    );
  }
}

class _NextEvent extends StatelessWidget {
  const _NextEvent({
    required this.event,
    required this.brief,
    required this.reminder,
    required this.now,
  });

  final CalendarEvent event;
  final EventBrief brief;
  final PlannedReminder? reminder;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final due = reminder != null && reminderIsDue(reminder!, now);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.secondaryContainer.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Next', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(
                '${event.title} · ${NimiteimFormatting.dayAndTime(event.startsAt)}',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (due) ...[
                const SizedBox(height: 8),
                Text('${event.title} is coming up.'),
              ],
              _ConsentOffer(event: event, now: now),
              if (brief.hasMatch && !brief.lines.isEmpty) ...[
                if (brief.lines.openActions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Open actions',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  for (final action in brief.lines.openActions)
                    _BriefLineTile(line: action),
                ],
                if (brief.lines.recentDecisions.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Recent decisions',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  for (final decision in brief.lines.recentDecisions)
                    _BriefLineTile(line: decision),
                ],
              ] else ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => context.go(NimiteimRoutes.record),
                  icon: const Icon(Icons.mic_none),
                  label: const Text('Record Conversation'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ConsentOffer extends ConsumerStatefulWidget {
  const _ConsentOffer({required this.event, required this.now});

  final CalendarEvent event;
  final DateTime now;

  @override
  ConsumerState<_ConsentOffer> createState() => _ConsentOfferState();
}

class _ConsentOfferState extends ConsumerState<_ConsentOffer> {
  String? _notice;

  @override
  Widget build(BuildContext context) {
    if (!consentOfferOpen(widget.event, widget.now)) {
      return const SizedBox.shrink();
    }
    final note = consentNoteFor(widget.event);
    if (note == null) {
      return const SizedBox.shrink();
    }
    final enabled = ref.watch(calendarControllerProvider).consentEmail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            const Expanded(child: Text('Email a consent note')),
            Switch(
              value: enabled,
              onChanged: (value) {
                ref
                    .read(calendarControllerProvider.notifier)
                    .setConsentEmail(value);
                if (!value) setState(() => _notice = null);
              },
            ),
          ],
        ),
        if (enabled) ...[
          Text(note.body),
          const SizedBox(height: 8),
          Text('To ${note.recipients.join(', ')}'),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () async {
              final delivery = await ref.read(consentMailerProvider).send(note);
              if (!mounted) return;
              setState(() => _notice = delivery.notice);
            },
            child: const Text('Send'),
          ),
          if (_notice != null) ...[const SizedBox(height: 8), Text(_notice!)],
        ],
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

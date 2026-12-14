import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/intelligence/meeting_ask.dart';
import 'follow_up_panel.dart';

/// Searches meetings you already kept and quotes the matching line.
class MeetingAskBox extends StatefulWidget {
  const MeetingAskBox({
    super.key,
    required this.meetings,
    this.label = 'Ask what was said',
  });

  final List<CapturedMeeting> meetings;
  final String label;

  @override
  State<MeetingAskBox> createState() => _MeetingAskBoxState();
}

class _MeetingAskBoxState extends State<MeetingAskBox> {
  final _question = TextEditingController();
  List<MeetingAskHit> _hits = const [];
  var _searched = false;

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  void _search() {
    setState(() {
      _searched = true;
      _hits = askMeetings(widget.meetings, _question.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.label,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _question,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: InputDecoration(
            hintText: 'shipping date, owner, decision',
            border: const OutlineInputBorder(),
            suffixIcon: IconButton(
              tooltip: 'Search',
              onPressed: _search,
              icon: const Icon(Icons.search),
            ),
          ),
        ),
        if (widget.meetings.length == 1) ...[
          const SizedBox(height: 12),
          FollowUpPanel(
            meeting: widget.meetings.single,
            buttonLabel: 'Draft a follow-up',
          ),
        ],
        if (_searched) ...[
          const SizedBox(height: 12),
          if (_hits.isEmpty)
            Text(
              'No matching lines in what you kept on this device.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            )
          else
            for (final hit in _hits)
              _HitTile(
                hit: hit,
                onTap: () => context.go(
                  NimiteimRoutes.meetingDetailFor(
                    hit.meetingId,
                    segmentId: hit.segmentId,
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _HitTile extends StatelessWidget {
  const _HitTile({required this.hit, required this.onTap});

  final MeetingAskHit hit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hit.citation,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(hit.quote),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

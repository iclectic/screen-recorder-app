import 'package:flutter/material.dart';

import '../../../shared/widgets/widgets.dart';

/// Placeholder for creating / joining a Nutrivoya conference.
///
/// LiveKit-powered audio conferencing is implemented in Milestone 5. This
/// shell keeps the route reachable from Home so navigation is wired up
/// end-to-end. When [meetingId] is provided it represents joining an existing
/// conference (deep-link target).
class CreateConferencePage extends StatelessWidget {
  const CreateConferencePage({super.key, this.meetingId});

  final String? meetingId;

  @override
  Widget build(BuildContext context) {
    final isJoining = meetingId != null;
    return Scaffold(
      appBar: AppBar(title: Text(isJoining ? 'Join Meeting' : 'Start Meeting')),
      body: EmptyStateView(
        icon: Icons.groups,
        title: isJoining ? 'Joining coming soon' : 'Conferencing coming soon',
        message: isJoining
            ? 'Joining a Nutrivoya meeting via invite link will arrive with '
                  'conferencing support.'
            : 'Audio conferencing with invites, mute, and server-side recording '
                  'will arrive with conferencing support.',
      ),
    );
  }
}

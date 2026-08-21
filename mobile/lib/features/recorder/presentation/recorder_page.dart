import 'package:flutter/material.dart';

import '../../../shared/widgets/widgets.dart';

/// Placeholder for the in-person recorder.
///
/// The full recorder (permission handling, audio session, timer, pause/resume,
/// upload, processing) is implemented in Milestone 2. This shell keeps the
/// route reachable from Home so navigation is wired up end-to-end.
class RecorderPage extends StatelessWidget {
  const RecorderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Record Conversation')),
      body: EmptyStateView(
        icon: Icons.mic_none,
        title: 'Recorder coming soon',
        message:
            'In-person recording with consent guidance, pause/resume, and safe '
            'local storage will arrive in the next milestone.',
      ),
    );
  }
}

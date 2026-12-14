import 'package:flutter/material.dart';

import '../../../core/intelligence/captured_meeting.dart';
import '../../../core/intelligence/workflow.dart';

/// Shows what a workflow would do. Nothing is sent until Run, and Run has
/// nowhere to send it in this build.
class WorkflowPanel extends StatefulWidget {
  const WorkflowPanel({super.key, required this.meeting});

  final CapturedMeeting meeting;

  @override
  State<WorkflowPanel> createState() => _WorkflowPanelState();
}

class _WorkflowPanelState extends State<WorkflowPanel> {
  WorkflowPreview? _preview;
  String? _notice;

  void _show() {
    setState(() {
      _preview = previewWorkflow(widget.meeting);
      _notice = null;
    });
  }

  void _run() {
    final preview = _preview;
    if (preview == null) return;
    final result = runWorkflow(preview);
    setState(() => _notice = result.notice);
  }

  @override
  Widget build(BuildContext context) {
    final preview = _preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: _show,
            child: const Text('Show what I would do'),
          ),
        ),
        if (preview != null) ...[
          const SizedBox(height: 8),
          for (final step in preview.steps) ...[
            Text(
              step.title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(step.detail),
            const SizedBox(height: 12),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(onPressed: _run, child: const Text('Run')),
          ),
          if (_notice != null) ...[const SizedBox(height: 8), Text(_notice!)],
        ],
      ],
    );
  }
}

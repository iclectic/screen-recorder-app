import '../models/enums.dart';
import 'captured_meeting.dart';
import 'follow_up.dart';

/// One step the person can read before anything is sent.
class WorkflowStep {
  const WorkflowStep({required this.title, required this.detail});

  final String title;
  final String detail;
}

/// What Nimiteim would do. Building this does not send it.
class WorkflowPreview {
  const WorkflowPreview({required this.steps});

  final List<WorkflowStep> steps;
}

class WorkflowRun {
  const WorkflowRun({required this.sent, required this.notice});

  final bool sent;
  final String notice;
}

/// The steps for one kept meeting. [network] is never called.
WorkflowPreview previewWorkflow(
  CapturedMeeting meeting, {
  void Function()? network,
}) {
  final draft = draftFollowUp(meeting);
  final tasks = meeting.actions
      .where((action) => action.status == ActionItemStatus.open)
      .map((action) => action.description.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  return WorkflowPreview(
    steps: [
      WorkflowStep(title: 'Draft the follow-up', detail: draft.text),
      WorkflowStep(
        title: 'Create the tasks',
        detail: tasks.isEmpty
            ? 'No open actions.'
            : tasks.map((task) => '- $task').join('\n'),
      ),
      const WorkflowStep(
        title: 'Write to a tool you connected',
        detail: 'No tool is connected. Nothing is sent.',
      ),
    ],
  );
}

/// Run is a separate tap. This version has no connected tool, so it does not send.
WorkflowRun runWorkflow(WorkflowPreview preview, {void Function()? network}) {
  return const WorkflowRun(
    sent: false,
    notice: 'Nothing was sent. No tool is connected.',
  );
}

import type { DesktopMeeting } from './note';

export interface WorkflowStep {
  title: string;
  detail: string;
}

export interface WorkflowPreview {
  steps: WorkflowStep[];
}

/** The steps for one kept meeting. [network] is never called. */
export function previewWorkflow(
  meeting: DesktopMeeting,
  network?: () => void,
): WorkflowPreview {
  void network;
  const tasks = meeting.actions.map((action) => action.trim()).filter((action) => action.length > 0);
  const followUp = [
    meeting.title.trim() || 'Follow-up',
    '',
    meeting.summary.trim(),
    '',
    'Decisions',
    ...meeting.decisions.filter((line) => line.trim()).map((line) => `- ${line.trim()}`),
    '',
    'Open actions',
    ...tasks.map((task) => `- ${task}`),
  ]
    .filter((line, index, all) => !(line === '' && all[index - 1] === ''))
    .join('\n')
    .trim();
  return {
    steps: [
      { title: 'Draft the follow-up', detail: followUp },
      {
        title: 'Create the tasks',
        detail: tasks.length === 0 ? 'No open actions.' : tasks.map((task) => `- ${task}`).join('\n'),
      },
      {
        title: 'Write to a tool you connected',
        detail: 'No tool is connected. Nothing is sent.',
      },
    ],
  };
}

export function runWorkflow(preview: WorkflowPreview, network?: () => void): { sent: boolean; notice: string } {
  void preview;
  void network;
  return { sent: false, notice: 'Nothing was sent. No tool is connected.' };
}

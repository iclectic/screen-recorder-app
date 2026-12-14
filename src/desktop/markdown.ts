import fs from 'fs';

import type { DesktopMeeting } from './note';

/** The note as Markdown. The audio path is not part of the note. */
export function renderMeetingMarkdown(meeting: DesktopMeeting): string {
  const title = meeting.title.trim() || 'Meeting';
  const lines = [
    `# ${title}`,
    '',
    meeting.capturedAt.slice(0, 10),
    '',
    '## Summary',
    meeting.summary.trim() || 'None kept.',
    '',
    '## Decisions',
    ...bullet(meeting.decisions),
    '',
    '## Actions',
    ...bullet(meeting.actions),
    '',
    '## Transcript',
    ...bullet(
      meeting.transcript
        .filter((segment) => segment.text.trim().length > 0)
        .map((segment) => {
          const speaker = segment.speakerLabel.trim() || 'Transcript';
          return `${speaker}: ${segment.text.trim()}`;
        }),
    ),
    '',
  ];
  return lines.join('\n');
}

function bullet(lines: string[]): string[] {
  const kept = lines.map((line) => line.trim()).filter((line) => line.length > 0);
  if (kept.length === 0) return ['None kept.'];
  return kept.map((line) => `- ${line}`);
}

/** Writes the note. The caller passes Markdown, not the database. */
export function writeMeetingMarkdown(filePath: string, markdown: string): void {
  fs.writeFileSync(filePath, markdown, 'utf8');
}

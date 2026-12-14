import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { renderMeetingMarkdown, writeMeetingMarkdown } from './markdown';
import type { DesktopMeeting } from './note';

test('a fixture meeting renders to Markdown without the audio path', () => {
  const meeting: DesktopMeeting = {
    id: 'm1',
    title: 'Design review',
    template: 'general',
    capturedAt: '2026-12-14T15:00:00.000Z',
    durationMs: 600000,
    audioPath: '/recordings/secret-launch.webm',
    summary: 'We kept the pilot price.',
    decisions: ['Price stays at the pilot rate'],
    points: [],
    actions: ['Send the deck'],
    transcript: [
      {
        id: 'line-1',
        speakerLabel: 'Speaker',
        text: 'Ship the proposal on Friday.',
        startMs: 4000,
      },
    ],
    transcriptNotice: null,
    source: 'desktop',
  };
  const markdown = renderMeetingMarkdown(meeting);
  assert.match(markdown, /^# Design review/);
  assert.match(markdown, /2026-12-14/);
  assert.match(markdown, /We kept the pilot price/);
  assert.match(markdown, /Price stays at the pilot rate/);
  assert.match(markdown, /Send the deck/);
  assert.match(markdown, /Ship the proposal on Friday/);
  assert.equal(markdown.includes(meeting.audioPath), false);
  assert.equal(markdown.includes('secret-launch'), false);

  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'nimiteim-md-'));
  const filePath = path.join(dir, 'design-review.md');
  writeMeetingMarkdown(filePath, markdown);
  const saved = fs.readFileSync(filePath, 'utf8');
  assert.equal(saved.includes(meeting.audioPath), false);
  assert.match(saved, /Send the deck/);
});

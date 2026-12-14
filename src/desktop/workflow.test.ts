import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import type { DesktopMeeting } from './note';
import { previewWorkflow } from './workflow';

describe('workflow', () => {
  it('a preview with no Run tap makes no network call', () => {
    const meeting: DesktopMeeting = {
      id: 'm1',
      title: 'Design review',
      template: 'general',
      capturedAt: '2026-12-14T15:00:00.000Z',
      durationMs: 60000,
      audioPath: '/recordings/m1.webm',
      summary: 'We kept the pilot price.',
      decisions: ['Price stays at the pilot rate'],
      points: [],
      actions: ['Send the deck'],
      transcript: [],
      transcriptNotice: null,
      source: 'desktop',
    };
    let networkCalls = 0;
    const preview = previewWorkflow(meeting, () => {
      networkCalls += 1;
    });
    assert.equal(networkCalls, 0);
    assert.equal(preview.steps[0]?.title, 'Draft the follow-up');
    assert.match(preview.steps[0]?.detail ?? '', /Price stays at the pilot rate/);
    assert.match(preview.steps[1]?.detail ?? '', /Send the deck/);
    assert.match(preview.steps[2]?.detail ?? '', /Nothing is sent/);
  });
});

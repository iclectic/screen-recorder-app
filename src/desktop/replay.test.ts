import assert from 'node:assert/strict';
import { describe, it } from 'node:test';

import { askMeetings, type DesktopMeeting } from './note';
import { replayFromAskHit } from './replay';

describe('replay', () => {
  it('seeks an Ask hit to that moment in the local file', () => {
    const meeting: DesktopMeeting = {
      id: 'm1',
      title: 'Design review',
      template: 'general',
      capturedAt: '2026-12-14T15:00:00.000Z',
      durationMs: 120000,
      audioPath: '/recordings/m1.webm',
      summary: '',
      decisions: [],
      points: [],
      actions: [],
      transcript: [
        {
          id: 'line-1',
          speakerLabel: 'Speaker',
          text: 'Ship the proposal on Friday.',
          startMs: 90000,
        },
      ],
      transcriptNotice: null,
      source: 'desktop',
    };
    const hit = askMeetings([meeting], 'proposal')[0];
    assert.ok(hit);
    const cue = replayFromAskHit(meeting.audioPath, hit.startMs);
    assert.equal(cue?.audioPath, '/recordings/m1.webm');
    assert.equal(cue?.startMs, 90000);
    assert.equal(replayFromAskHit('https://example.com/m1.webm', hit.startMs), null);
  });
});

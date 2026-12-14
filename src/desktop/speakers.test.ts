import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { askMeetings, type DesktopMeeting, type TranscriptLine } from './note';
import { applySpeakerNames, clipForSpeaker, renameSpeakerLines } from './speakers';
import { loadSpeakerNames, saveSpeakerNames } from './store';

function line(patch: Partial<TranscriptLine> & Pick<TranscriptLine, 'id' | 'text'>): TranscriptLine {
  return {
    speakerLabel: 'Speaker 2',
    speakerId: 'spk-2',
    startMs: 0,
    endMs: 2000,
    ...patch,
  };
}

function meeting(transcript: TranscriptLine[], id = 'm1'): DesktopMeeting {
  return {
    id,
    title: 'Design review',
    template: 'general',
    capturedAt: '2026-12-14T15:00:00.000Z',
    durationMs: 60000,
    audioPath: `/recordings/${id}.webm`,
    summary: '',
    decisions: [],
    points: [],
    actions: [],
    transcript,
    transcriptNotice: null,
    source: 'desktop',
  };
}

test('renaming a speaker updates every line with that id, and Ask shows the name', () => {
  const renamed = renameSpeakerLines(
    [
      line({ id: 'a', text: 'Send the deck Friday.' }),
      line({ id: 'b', speakerId: 'spk-1', speakerLabel: 'Speaker 1', text: 'I can review it.' }),
      line({ id: 'c', text: 'And the notes.' }),
    ],
    'spk-2',
    'Chioma',
  );
  assert.deepEqual(
    renamed.map((item) => item.speakerLabel),
    ['Chioma', 'Speaker 1', 'Chioma'],
  );
  assert.equal(renamed[2].text, 'And the notes.');
  const hits = askMeetings([meeting(renamed)], 'deck Friday');
  assert.equal(hits[0]?.source, 'Chioma');
  assert.match(hits[0]?.quote ?? '', /Friday/);
});

test('a later meeting keeps the name only for the same speaker id', () => {
  const names = { 'spk-2': 'Chioma' };
  const same = applySpeakerNames(
    meeting([line({ id: 'a', text: 'The deck is ready.' })], 'm2'),
    names,
  );
  const other = applySpeakerNames(
    meeting(
      [
        line({
          id: 'b',
          speakerId: 'spk-9',
          speakerLabel: 'Speaker 2',
          text: 'Chioma already sent the deck.',
        }),
      ],
      'm3',
    ),
    names,
  );
  assert.equal(same.transcript[0]?.speakerLabel, 'Chioma');
  assert.equal(other.transcript[0]?.speakerLabel, 'Speaker 2');

  const clip = clipForSpeaker('/recordings/m1.webm', [
    line({ id: 'a', text: 'Hello.', startMs: 12000, endMs: 40000 }),
  ]);
  assert.equal(clip?.audioPath, '/recordings/m1.webm');
  assert.equal(clip?.startMs, 12000);
  assert.equal(clip?.endMs, 20000);
  assert.equal(clipForSpeaker('https://example.com/a.webm', [line({ id: 'a', text: 'Hello.' })]), null);
});

test('speaker names stay in a file on this computer', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'nimiteim-speakers-'));
  saveSpeakerNames(root, { 'spk-2': 'Chioma' });
  assert.deepEqual(loadSpeakerNames(root), { 'spk-2': 'Chioma' });
});

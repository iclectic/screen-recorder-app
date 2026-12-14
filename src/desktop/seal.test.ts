import assert from 'node:assert/strict';
import test from 'node:test';

import type { DesktopMeeting } from './note';
import { meetingSyncJson, openPlaintext, openSealedNote, sealDesktopMeeting, sealPlaintext, sealedNoteRow } from './seal';

const vectorPlaintext = JSON.stringify({
  v: 1,
  id: 'm1',
  title: 'Design review',
  secret: 'swordfish-decision',
});

test('a locked note matches the shared box and hides the words', () => {
  const salt = Buffer.from('0123456789abcdef');
  const nonce = Buffer.from('abcdef012345');
  const packed = sealPlaintext(vectorPlaintext, 'correct horse', salt, nonce, 1000);
  assert.equal(
    packed.toString('base64'),
    'YWJjZGVmMDEyMzQ1We/FJwirQsZe4mM9SajY3a20iJkHs31QbTFKYhhLszYlqqQNwWoqJKMVteEhaXGjbk31Igg5Fjl6pdlRyi3r9zkRA+AnCXv7kRzol0miwaRQwcTBSgnX',
  );
  assert.equal(packed.toString('utf8').includes('swordfish'), false);
  assert.equal(openPlaintext(packed, 'correct horse', salt, 1000), vectorPlaintext);
  assert.throws(() => openPlaintext(packed, 'wrong horse', salt, 1000));
});

test('sealing a desktop note leaves the audio path and the title out of the row', () => {
  const meeting: DesktopMeeting = {
    id: 'desk-1',
    title: 'Pricing call',
    template: 'client',
    capturedAt: '2026-12-14T15:00:00.000Z',
    durationMs: 60000,
    audioPath: '/tmp/secret-pricing.webm',
    summary: 'They asked for the December price.',
    decisions: ['Hold the price'],
    points: [],
    actions: ['Send the note'],
    transcript: [{ id: 'desk-1-line-1', speakerLabel: 'Speaker', text: 'December price', startMs: 0 }],
    transcriptNotice: null,
    source: 'desktop',
  };
  const sealed = sealDesktopMeeting(meeting, 'correct horse', {
    salt: Buffer.from('0123456789abcdef'),
    nonce: Buffer.from('abcdef012345'),
    iterations: 1000,
  });
  const row = JSON.stringify(sealedNoteRow('user-1', sealed));
  assert.equal(row.includes('Pricing call'), false);
  assert.equal(row.includes('December price'), false);
  assert.equal(row.includes('secret-pricing'), false);
  assert.equal(row.includes('/tmp/'), false);
  const opened = openSealedNote(sealed, 'correct horse');
  assert.equal(opened.title, 'Pricing call');
  assert.equal(JSON.stringify(meetingSyncJson(meeting)).includes('secret-pricing'), false);
});

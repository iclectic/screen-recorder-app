import assert from 'node:assert/strict';
import test from 'node:test';

import {
  acceptPrompt,
  applySilence,
  cancelCountdown,
  defaultAutoStartSettings,
  ignorePrompt,
  keepAudioIfRecording,
  offerLabel,
  silenceStretchSeconds,
  tickCountdown,
  watchCall,
  type AutoStartSettings,
  type CallSignal,
  type WatchState,
} from './auto_start';

const now = Date.parse('2026-12-14T15:00:00.000Z');

function signal(patch: Partial<CallSignal> = {}): CallSignal {
  return {
    micApp: 'Zoom Meeting',
    event: { title: 'Design review', startsAt: now },
    now,
    ...patch,
  };
}

test('a known meeting app during an event shows the offer', () => {
  const state = watchCall(defaultAutoStartSettings(), signal());
  assert.equal(state.phase, 'prompt');
  assert.equal(offerLabel, 'Start Nimiteim?');
  assert.equal(state.eventTitle, 'Design review');
  assert.equal(state.audioPath, null);
});

test('ignoring the offer does nothing and writes no file', async () => {
  const offered = watchCall(defaultAutoStartSettings(), signal());
  const ignored = ignorePrompt(offered);
  assert.equal(ignored.phase, 'idle');
  const files = recordingFiles();
  assert.equal(await keepAudioIfRecording(ignored, 'rec', Uint8Array.of(1), files), null);
  assert.equal(files.writes, 0);
});

test('automatic start counts down, and cancel leaves no audio file', async () => {
  const settings: AutoStartSettings = { ...defaultAutoStartSettings(), automatic: true };
  let state = watchCall(settings, signal());
  assert.equal(state.phase, 'countdown');
  assert.equal(state.countdownRemaining, 5);
  const files = recordingFiles();
  assert.equal(await keepAudioIfRecording(state, 'rec', Uint8Array.of(1), files), null);

  state = cancelCountdown(state);
  assert.equal(state.phase, 'idle');
  assert.equal(state.audioPath, null);
  assert.equal(await keepAudioIfRecording(state, 'rec', Uint8Array.of(1), files), null);
  assert.equal(files.writes, 0);
});

test('a finished countdown may keep audio, and only then', async () => {
  const settings: AutoStartSettings = { ...defaultAutoStartSettings(), automatic: true, countdownSeconds: 2 };
  let state = watchCall(settings, signal());
  state = tickCountdown(state);
  assert.equal(state.phase, 'countdown');
  state = tickCountdown(state);
  assert.equal(state.phase, 'recording');
  const files = recordingFiles();
  const path = await keepAudioIfRecording(state, 'rec', Uint8Array.of(1, 2), files);
  assert.equal(path, '/recordings/rec.webm');
  assert.equal(files.writes, 1);
});

test('a voice memo and an excluded app do not offer', () => {
  assert.equal(watchCall(defaultAutoStartSettings(), signal({ micApp: 'Voice Memos' })).phase, 'idle');
  const excluded: AutoStartSettings = { ...defaultAutoStartSettings(), excludedApps: ['Zoom'] };
  assert.equal(watchCall(excluded, signal()).phase, 'idle');
  assert.equal(watchCall(defaultAutoStartSettings(), signal({ event: null })).phase, 'idle');
});

test('silence stops into review and does not discard', async () => {
  const started = acceptPrompt(watchCall(defaultAutoStartSettings(), signal()));
  const recording: WatchState = { ...started, audioPath: '/recordings/rec.webm' };
  const quiet = applySilence(recording, silenceStretchSeconds - 1);
  assert.equal(quiet.state.phase, 'recording');
  assert.equal(quiet.discard, false);
  const stopped = applySilence(recording, silenceStretchSeconds);
  assert.equal(stopped.state.phase, 'review');
  assert.equal(stopped.state.audioPath, '/recordings/rec.webm');
  assert.equal(stopped.discard, false);
});

test('in person counts down only when that setting is on and a calendar event is current', async () => {
  const off = watchCall(defaultAutoStartSettings(), signal({ micApp: null }));
  assert.equal(off.phase, 'idle');

  const on: AutoStartSettings = { ...defaultAutoStartSettings(), inPerson: true, automatic: false };
  const state = watchCall(on, signal({ micApp: null }));
  assert.equal(state.phase, 'countdown');
  assert.equal(state.audioPath, null);

  const files = recordingFiles();
  assert.equal(await keepAudioIfRecording(cancelCountdown(state), 'rec', Uint8Array.of(1), files), null);
  assert.equal(files.writes, 0);

  const voice = watchCall(on, signal({ micApp: 'Voice Memos' }));
  assert.equal(voice.phase, 'idle');
});

function recordingFiles(): { writes: number; write(id: string, bytes: Uint8Array): Promise<string> } {
  return {
    writes: 0,
    async write(id) {
      this.writes += 1;
      return `/recordings/${id}.webm`;
    },
  };
}

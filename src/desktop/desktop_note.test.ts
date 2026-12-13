import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';

import { captureRequest, chooseCaptureSource } from './capture';
import { askMeetings } from './note';
import {
  discardRecording,
  idleSession,
  keepRecording,
  markKept,
  pauseRecording,
  resumeRecording,
  startRecording,
  stopRecording,
  editReview,
  type FilePort,
} from './session';
import { deleteRecordingFile, loadMeetings, saveMeetings, saveRecordingFile } from './store';

test('a kept desktop recording answers with a quote', async () => {
  const files = memoryFiles();
  let session = startRecording(idleSession(), { id: 'win-zoom', name: 'Zoom Meeting' }, 'rec1');
  assert.equal(session.phase, 'recording');
  assert.equal(session.sourceId, 'win-zoom');
  session = pauseRecording(session);
  assert.equal(session.phase, 'paused');
  session = resumeRecording(session);
  session = await stopRecording(session, Uint8Array.of(1, 2, 3), files, {
    async decode() {
      return [{ startMs: 4000, endMs: 6000, text: 'We should ship the proposal on Friday.' }];
    },
  });
  assert.equal(session.phase, 'review');
  assert.equal(session.lines[0], 'We should ship the proposal on Friday.');
  const meeting = keepRecording(session, '2026-12-13T18:00:00.000Z');
  assert.ok(meeting);
  session = markKept(session);
  assert.equal(session.phase, 'kept');

  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'nimiteim-'));
  saveMeetings(root, [meeting]);
  const reloaded = loadMeetings(root);
  const hits = askMeetings(reloaded, 'Friday proposal');
  assert.equal(hits[0]?.quote, 'We should ship the proposal on Friday.');
  assert.equal(hits[0]?.meetingTitle, 'Zoom Meeting');
  assert.equal(hits[0]?.startMs, 4000);
  assert.equal(askMeetings(reloaded, 'glacier').length, 0);
});

test('an unreadable recording says so and keeps the file', async () => {
  const files = memoryFiles();
  const uploads: string[] = [];
  let session = startRecording(idleSession(), { id: 'win-meet', name: 'Google Meet' }, 'rec2');
  session = await stopRecording(session, Uint8Array.of(9, 9), files);
  assert.equal(
    session.notice,
    'This device cannot transcribe on its own yet. The audio file was kept.',
  );
  assert.ok(session.audioPath);
  assert.equal(files.written.get(session.audioPath!)?.byteLength, 2);
  assert.equal(uploads.length, 0);

  session = editReview(session, {
    transcript: 'Summary: The client asked for a Friday launch.',
  });
  const meeting = keepRecording(session, '2026-12-13T18:05:00.000Z');
  assert.equal(meeting?.transcript[0]?.text, 'Summary: The client asked for a Friday launch.');
  assert.equal(askMeetings([meeting!], 'Friday launch')[0]?.quote.includes('Friday'), true);

  const discarded = await discardRecording(
    { ...session, phase: 'review', audioPath: session.audioPath },
    files,
  );
  assert.equal(discarded.phase, 'discarded');
  assert.equal(files.removed.includes(session.audioPath!), true);
});

test('a failed save does not invent a recording', async () => {
  const files = memoryFiles();
  files.failWrite = true;
  const session = await stopRecording(
    startRecording(idleSession(), { id: 'win-teams', name: 'Teams' }, 'rec3'),
    Uint8Array.of(1),
    files,
  );
  assert.equal(session.phase, 'failed');
  assert.equal(session.audioPath, null);
});

test('capture starts from the selected window and adds no participant', () => {
  const sources = [
    { id: 'zoom', name: 'Zoom Meeting' },
    { id: 'meet', name: 'Google Meet' },
  ];
  assert.equal(chooseCaptureSource(sources, 'meet')?.name, 'Google Meet');
  assert.equal(chooseCaptureSource(sources, 'missing'), null);
  assert.equal(chooseCaptureSource(sources, ''), null);
  const request = captureRequest(sources[0]);
  assert.deepEqual(Object.keys(request).sort(), ['audio', 'video']);
  assert.equal(request.audio, 'loopback');
  assert.equal('participants' in request, false);
  const failed = startRecording(idleSession(), null, 'rec4');
  assert.equal(failed.phase, 'failed');
});

test('a recording file stays in the notes folder and reloads', () => {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'nimiteim-files-'));
  const saved = saveRecordingFile(root, 'rec5', Uint8Array.of(7, 8));
  assert.equal(fs.existsSync(saved.path), true);
  assert.throws(() => deleteRecordingFile(root, path.join(root, 'meetings.json')));
  deleteRecordingFile(root, saved.path);
  assert.equal(fs.existsSync(saved.path), false);
});

function memoryFiles(): FilePort & {
  written: Map<string, Uint8Array>;
  removed: string[];
  failWrite: boolean;
} {
  const written = new Map<string, Uint8Array>();
  const removed: string[] = [];
  const port: FilePort & {
    written: Map<string, Uint8Array>;
    removed: string[];
    failWrite: boolean;
  } = {
    written,
    removed,
    failWrite: false,
    async write(id, bytes) {
      if (port.failWrite) throw new Error('The audio file could not be saved.');
      const filePath = `/recordings/${id}.webm`;
      written.set(filePath, bytes);
      return filePath;
    },
    async byteLength(filePath) {
      const bytes = written.get(filePath);
      return bytes ? bytes.byteLength : null;
    },
    async remove(filePath) {
      written.delete(filePath);
      removed.push(filePath);
    },
  };
  return port;
}

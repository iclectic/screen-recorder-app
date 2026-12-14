import fs from 'fs';
import path from 'path';

import type { DesktopMeeting } from './note';

const idPattern = /^[A-Za-z0-9_-]{1,80}$/;

export function notesLayout(root: string): { meetingsFile: string; recordingsDir: string } {
  return {
    meetingsFile: path.join(root, 'meetings.json'),
    recordingsDir: path.join(root, 'recordings'),
  };
}

export function saveRecordingFile(
  root: string,
  id: string,
  bytes: Uint8Array,
): { path: string; byteLength: number } {
  assertId(id);
  const { recordingsDir } = notesLayout(root);
  fs.mkdirSync(recordingsDir, { recursive: true });
  const filePath = path.join(recordingsDir, `${id}.webm`);
  fs.writeFileSync(filePath, bytes);
  return { path: filePath, byteLength: bytes.byteLength };
}

export function recordingByteLength(filePath: string): number | null {
  if (!fs.existsSync(filePath)) return null;
  return fs.statSync(filePath).size;
}

export function loadMeetings(root: string): DesktopMeeting[] {
  const { meetingsFile } = notesLayout(root);
  if (!fs.existsSync(meetingsFile)) return [];
  const parsed = JSON.parse(fs.readFileSync(meetingsFile, 'utf8')) as unknown;
  if (!Array.isArray(parsed)) return [];
  return parsed as DesktopMeeting[];
}

export function saveMeetings(root: string, meetings: DesktopMeeting[]): void {
  fs.mkdirSync(root, { recursive: true });
  const { meetingsFile } = notesLayout(root);
  fs.writeFileSync(meetingsFile, JSON.stringify(meetings, null, 2));
}

export function loadSpeakerNames(root: string): Record<string, string> {
  const file = path.join(root, 'speaker-names.json');
  if (!fs.existsSync(file)) return {};
  const parsed = JSON.parse(fs.readFileSync(file, 'utf8')) as unknown;
  if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) return {};
  const names: Record<string, string> = {};
  for (const [id, name] of Object.entries(parsed)) {
    if (typeof name === 'string' && name.trim() && id.trim()) names[id] = name.trim();
  }
  return names;
}

export function saveSpeakerNames(root: string, names: Record<string, string>): void {
  fs.mkdirSync(root, { recursive: true });
  fs.writeFileSync(path.join(root, 'speaker-names.json'), JSON.stringify(names, null, 2));
}

export function deleteRecordingFile(root: string, filePath: string): void {
  const { recordingsDir } = notesLayout(root);
  const resolvedDir = path.resolve(recordingsDir);
  const resolvedFile = path.resolve(filePath);
  if (resolvedFile !== resolvedDir && !resolvedFile.startsWith(resolvedDir + path.sep)) {
    throw new Error('Refusing to delete a file outside the recordings folder.');
  }
  if (fs.existsSync(resolvedFile)) fs.unlinkSync(resolvedFile);
}

function assertId(id: string): void {
  if (!idPattern.test(id)) throw new Error('Invalid recording id.');
}

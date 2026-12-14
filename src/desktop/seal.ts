import { createCipheriv, createDecipheriv, pbkdf2Sync, randomBytes } from 'node:crypto';

import type { DesktopMeeting } from './note';

export const syncKdfIterations = 210000;
export const syncKdfName = 'pbkdf2-sha256';

export interface SealedNote {
  meetingId: string;
  revision: number;
  kdf: string;
  iterations: number;
  salt: string;
  box: string;
}

export function meetingSyncJson(meeting: DesktopMeeting): Record<string, unknown> {
  return {
    v: 1,
    id: meeting.id,
    title: meeting.title,
    template: meeting.template,
    capturedAt: meeting.capturedAt,
    durationMs: meeting.durationMs,
    summary: meeting.summary,
    decisions: meeting.decisions,
    points: meeting.points,
    actions: meeting.actions.map((description, index) => ({
      id: `${meeting.id}-action-${index + 1}`,
      description,
      status: 'open',
    })),
    transcript: meeting.transcript.map((line) => ({
      id: line.id,
      speakerLabel: line.speakerLabel ?? null,
      text: line.text,
      startMs: line.startMs,
    })),
    transcriptNotice: meeting.transcriptNotice,
  };
}

export function sealPlaintext(
  plaintext: string,
  passphrase: string,
  salt: Buffer,
  nonce: Buffer,
  iterations = syncKdfIterations,
): Buffer {
  const key = pbkdf2Sync(passphrase, salt, iterations, 32, 'sha256');
  const cipher = createCipheriv('aes-256-gcm', key, nonce);
  const encrypted = Buffer.concat([cipher.update(plaintext, 'utf8'), cipher.final()]);
  return Buffer.concat([nonce, encrypted, cipher.getAuthTag()]);
}

export function openPlaintext(packed: Buffer, passphrase: string, salt: Buffer, iterations: number): string {
  if (packed.length < 12 + 16) {
    throw new Error('That passphrase does not open this note.');
  }
  const key = pbkdf2Sync(passphrase, salt, iterations, 32, 'sha256');
  const nonce = packed.subarray(0, 12);
  const tag = packed.subarray(packed.length - 16);
  const data = packed.subarray(12, packed.length - 16);
  const decipher = createDecipheriv('aes-256-gcm', key, nonce);
  decipher.setAuthTag(tag);
  try {
    return Buffer.concat([decipher.update(data), decipher.final()]).toString('utf8');
  } catch {
    throw new Error('That passphrase does not open this note.');
  }
}

export function sealDesktopMeeting(
  meeting: DesktopMeeting,
  passphrase: string,
  options?: { salt?: Buffer; nonce?: Buffer; iterations?: number; revision?: number },
): SealedNote {
  const salt = options?.salt ?? randomBytes(16);
  const nonce = options?.nonce ?? randomBytes(12);
  const iterations = options?.iterations ?? syncKdfIterations;
  const plaintext = JSON.stringify(meetingSyncJson(meeting));
  const packed = sealPlaintext(plaintext, passphrase, salt, nonce, iterations);
  return {
    meetingId: meeting.id,
    revision: options?.revision ?? 1,
    kdf: syncKdfName,
    iterations,
    salt: salt.toString('base64'),
    box: packed.toString('base64'),
  };
}

export function openSealedNote(note: SealedNote, passphrase: string): Record<string, unknown> {
  const plaintext = openPlaintext(
    Buffer.from(note.box, 'base64'),
    passphrase,
    Buffer.from(note.salt, 'base64'),
    note.iterations,
  );
  return JSON.parse(plaintext) as Record<string, unknown>;
}

export function sealedNoteRow(userId: string, note: SealedNote): Record<string, unknown> {
  return {
    user_id: userId,
    meeting_id: note.meetingId,
    revision: note.revision,
    kdf: note.kdf,
    iterations: note.iterations,
    salt: note.salt,
    box: note.box,
  };
}

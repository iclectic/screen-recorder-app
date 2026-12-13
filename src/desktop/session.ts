import {
  type DesktopMeeting,
  type FileStat,
  type NoteTemplateId,
  type SpeechDecoder,
  draftOnDevice,
  fieldsFor,
  meetingFromReview,
  transcribeFile,
  unavailableDecoder,
} from './note';
import type { CaptureSource } from './capture';

/** The same states the phone uses, named for a recording that stays on this computer. */
export type DesktopPhase =
  | 'idle'
  | 'recording'
  | 'paused'
  | 'review'
  | 'kept'
  | 'discarded'
  | 'failed';

export interface DesktopSession {
  phase: DesktopPhase;
  sourceId: string | null;
  sourceName: string | null;
  meetingId: string | null;
  audioPath: string | null;
  elapsedSeconds: number;
  template: NoteTemplateId;
  title: string;
  lines: string[];
  lineStarts: (number | null)[];
  fieldTexts: string[];
  notice: string | null;
  error: string | null;
}

export interface FilePort extends FileStat {
  write(id: string, bytes: Uint8Array): Promise<string>;
  remove(filePath: string): Promise<void>;
}

export function idleSession(): DesktopSession {
  return {
    phase: 'idle',
    sourceId: null,
    sourceName: null,
    meetingId: null,
    audioPath: null,
    elapsedSeconds: 0,
    template: 'general',
    title: '',
    lines: [],
    lineStarts: [],
    fieldTexts: fieldsFor('general').map(() => ''),
    notice: null,
    error: null,
  };
}

export function startRecording(
  session: DesktopSession,
  source: CaptureSource | null,
  meetingId: string,
): DesktopSession {
  if (!canStart(session.phase)) return session;
  if (!source || !source.id.trim()) {
    return {
      ...idleSession(),
      phase: 'failed',
      error: 'Choose a window before recording.',
    };
  }
  return {
    ...idleSession(),
    phase: 'recording',
    sourceId: source.id,
    sourceName: source.name,
    meetingId,
    template: session.template,
    fieldTexts: fieldsFor(session.template).map(() => ''),
  };
}

export function pauseRecording(session: DesktopSession): DesktopSession {
  if (session.phase !== 'recording') return session;
  return { ...session, phase: 'paused' };
}

export function resumeRecording(session: DesktopSession): DesktopSession {
  if (session.phase !== 'paused') return session;
  return { ...session, phase: 'recording' };
}

export function tickRecording(session: DesktopSession): DesktopSession {
  if (session.phase !== 'recording') return session;
  return { ...session, elapsedSeconds: session.elapsedSeconds + 1 };
}

export async function stopRecording(
  session: DesktopSession,
  bytes: Uint8Array,
  files: FilePort,
  decoder: SpeechDecoder = unavailableDecoder,
): Promise<DesktopSession> {
  if (session.phase !== 'recording' && session.phase !== 'paused') return session;
  const id = session.meetingId;
  if (!id) {
    return { ...session, phase: 'failed', error: 'This recording has no id.' };
  }
  let audioPath: string;
  try {
    audioPath = await files.write(id, bytes);
  } catch (error) {
    return {
      ...session,
      phase: 'failed',
      audioPath: null,
      error: error instanceof Error ? error.message : 'The audio file could not be saved.',
    };
  }
  const result = await transcribeFile(audioPath, files, decoder);
  const lines = result.lines.map((line) => line.text);
  return {
    ...session,
    phase: 'review',
    audioPath,
    notice: result.notice,
    error: null,
    lines,
    lineStarts: result.lines.map((line) => line.startMs),
    fieldTexts: draftOnDevice(session.template, lines).fields.map((field) => field.text),
  };
}

export function editReview(
  session: DesktopSession,
  patch: { title?: string; template?: NoteTemplateId; transcript?: string },
): DesktopSession {
  if (session.phase !== 'review') return session;
  const template = patch.template ?? session.template;
  const lines =
    patch.transcript !== undefined ? splitLines(patch.transcript) : session.lines;
  const redraft = patch.template !== undefined || patch.transcript !== undefined;
  return {
    ...session,
    title: patch.title ?? session.title,
    template,
    lines,
    lineStarts: patch.transcript !== undefined ? lines.map(() => null) : session.lineStarts,
    fieldTexts: redraft
      ? draftOnDevice(template, lines).fields.map((field) => field.text)
      : session.fieldTexts,
  };
}

export function editField(session: DesktopSession, index: number, text: string): DesktopSession {
  if (session.phase !== 'review') return session;
  const fieldTexts = session.fieldTexts.slice();
  if (index < 0 || index >= fieldTexts.length) return session;
  fieldTexts[index] = text;
  return { ...session, fieldTexts };
}

export function keepRecording(session: DesktopSession, capturedAt: string): DesktopMeeting | null {
  if (session.phase !== 'review' || !session.audioPath || !session.meetingId) return null;
  return meetingFromReview({
    id: session.meetingId,
    title: session.title || session.sourceName || 'Desktop recording',
    template: session.template,
    capturedAt,
    durationMs: session.elapsedSeconds * 1000,
    audioPath: session.audioPath,
    lines: session.lines,
    lineStarts: session.lineStarts,
    fieldTexts: session.fieldTexts,
    notice: session.notice,
  });
}

export function markKept(session: DesktopSession): DesktopSession {
  if (session.phase !== 'review') return session;
  return { ...session, phase: 'kept', error: null };
}

export async function discardRecording(
  session: DesktopSession,
  files: FilePort,
): Promise<DesktopSession> {
  if (session.phase !== 'review' && session.phase !== 'recording' && session.phase !== 'paused') {
    return session;
  }
  if (session.audioPath) await files.remove(session.audioPath);
  return {
    ...idleSession(),
    phase: 'discarded',
  };
}

function canStart(phase: DesktopPhase): boolean {
  return phase === 'idle' || phase === 'kept' || phase === 'discarded' || phase === 'failed';
}

function splitLines(raw: string): string[] {
  return raw
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter((line) => line.length > 0);
}

import type { DesktopMeeting, TranscriptLine } from './note';

/** Longest clip we play for one speaker, inside the file already kept. */
export const speakerClipMaxMs = 8000;

export interface SpeakerGroup {
  speakerKey: string;
  label: string;
  speakerId: string | null;
  lines: TranscriptLine[];
}

export interface SpeakerClip {
  audioPath: string;
  startMs: number;
  endMs: number;
}

export function speakerKeyOf(line: TranscriptLine): string {
  const id = line.speakerId?.trim();
  if (id) return id;
  const label = line.speakerLabel.trim();
  if (label) return `label:${label}`;
  return 'speaker';
}

export function rememberedSpeakerId(speakerKey: string): string | null {
  if (!speakerKey || speakerKey === 'speaker' || speakerKey.startsWith('label:')) return null;
  return speakerKey;
}

export function groupSpeakers(lines: TranscriptLine[]): SpeakerGroup[] {
  const order: string[] = [];
  const buckets = new Map<string, TranscriptLine[]>();
  for (const line of lines) {
    const key = speakerKeyOf(line);
    let bucket = buckets.get(key);
    if (!bucket) {
      bucket = [];
      buckets.set(key, bucket);
      order.push(key);
    }
    bucket.push(line);
  }
  return order.map((key) => {
    const grouped = buckets.get(key) ?? [];
    const label = grouped[0]?.speakerLabel.trim() || 'Speaker';
    return { speakerKey: key, label, speakerId: rememberedSpeakerId(key), lines: grouped };
  });
}

/** Every line with this speaker id shows the new name. The words stay. */
export function renameSpeakerLines(
  lines: TranscriptLine[],
  speakerKey: string,
  name: string,
): TranscriptLine[] {
  const trimmed = name.trim();
  if (!trimmed) return lines;
  return lines.map((line) =>
    speakerKeyOf(line) === speakerKey ? { ...line, speakerLabel: trimmed } : line,
  );
}

/** Later meetings pick up a name only when the local speaker id matches. */
export function applySpeakerNames(
  meeting: DesktopMeeting,
  namesBySpeakerId: Record<string, string>,
): DesktopMeeting {
  let changed = false;
  const transcript = meeting.transcript.map((line) => {
    const id = line.speakerId?.trim();
    const remembered = id ? namesBySpeakerId[id]?.trim() : '';
    if (!remembered || remembered === line.speakerLabel) return line;
    changed = true;
    return { ...line, speakerLabel: remembered };
  });
  return changed ? { ...meeting, transcript } : meeting;
}

export function clipForSpeaker(audioPath: string, lines: TranscriptLine[]): SpeakerClip | null {
  const path = audioPath.trim();
  const lower = path.toLowerCase();
  if (!path || lower.startsWith('http://') || lower.startsWith('https://')) return null;
  for (const line of lines) {
    if (line.startMs == null || line.startMs < 0) continue;
    const natural =
      line.endMs != null && line.endMs > line.startMs ? line.endMs : line.startMs + speakerClipMaxMs;
    const endMs = natural - line.startMs > speakerClipMaxMs ? line.startMs + speakerClipMaxMs : natural;
    return { audioPath: path, startMs: line.startMs, endMs };
  }
  return null;
}

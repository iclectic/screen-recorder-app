/**
 * The same note the phone keeps: a shape filled only from lines that name
 * its fields, search that quotes those lines, and a transcriber that does
 * not upload the file.
 */

export type NoteTemplateId =
  | 'general'
  | 'standup'
  | 'client'
  | 'interview'
  | 'oneOnOne'
  | 'decisions';

export type NoteSlot = 'summary' | 'decision' | 'action' | 'point';

export interface NoteFieldSpec {
  name: string;
  cues: string[];
  slot: NoteSlot;
}

export interface NoteField {
  name: string;
  text: string;
  slot: NoteSlot;
}

export interface NoteDraft {
  template: NoteTemplateId;
  fields: NoteField[];
  notice: string | null;
}

export const templateOrder: NoteTemplateId[] = [
  'general',
  'standup',
  'client',
  'interview',
  'oneOnOne',
  'decisions',
];

export function templateLabel(template: NoteTemplateId): string {
  switch (template) {
    case 'general':
      return 'General';
    case 'standup':
      return 'Standup';
    case 'client':
      return 'Client call';
    case 'interview':
      return 'Interview';
    case 'oneOnOne':
      return '1:1';
    case 'decisions':
      return 'Decisions';
  }
}

export function fieldsFor(template: NoteTemplateId): NoteFieldSpec[] {
  switch (template) {
    case 'standup':
      return [
        { name: 'What moved', cues: ['what moved'], slot: 'summary' },
        { name: 'What is blocked', cues: ['what is blocked'], slot: 'action' },
        { name: 'Who is next', cues: ['who is next'], slot: 'action' },
      ];
    case 'client':
      return [
        {
          name: 'What they asked',
          cues: ['what they asked', 'what the client asked'],
          slot: 'summary',
        },
        {
          name: 'What you promised',
          cues: ['what you promised', 'what we promised'],
          slot: 'decision',
        },
        {
          name: 'When you follow up',
          cues: ['when you follow up', 'when we follow up'],
          slot: 'action',
        },
      ];
    case 'interview':
      return [
        { name: 'The role', cues: ['the role'], slot: 'point' },
        { name: 'The signal', cues: ['the signal'], slot: 'summary' },
        {
          name: 'The decision still open',
          cues: ['the decision still open', 'decision still open'],
          slot: 'decision',
        },
      ];
    case 'oneOnOne':
      return [
        { name: 'What they needed', cues: ['what they needed'], slot: 'summary' },
        {
          name: 'What you agreed',
          cues: ['what you agreed', 'what we agreed'],
          slot: 'decision',
        },
        {
          name: 'The follow-up',
          cues: ['the follow-up', 'the follow up'],
          slot: 'action',
        },
      ];
    case 'decisions':
      return [
        { name: 'The decision', cues: ['the decision'], slot: 'decision' },
        { name: 'The owner', cues: ['the owner'], slot: 'action' },
        {
          name: 'What happens if it slips',
          cues: ['what happens if it slips'],
          slot: 'point',
        },
      ];
    case 'general':
      return [
        { name: 'Summary', cues: ['summary'], slot: 'summary' },
        { name: 'Points', cues: ['points', 'point'], slot: 'point' },
        { name: 'Decisions', cues: ['decisions', 'decision'], slot: 'decision' },
      ];
  }
}

export function draftOnDevice(template: NoteTemplateId, lines: string[]): NoteDraft {
  const specs = fieldsFor(template);
  const found = new Map<string, string[]>();
  const cues = specs
    .flatMap((spec) => spec.cues.map((cue) => ({ spec, cue })))
    .sort((a, b) => b.cue.length - a.cue.length);

  for (const raw of lines) {
    for (const part of raw.split(/\r?\n/)) {
      const body = withoutSpeaker(part, specs);
      if (!body) continue;
      for (const candidate of cues) {
        const value = readCue(body, candidate.cue);
        if (value == null) continue;
        const list = found.get(candidate.spec.name) ?? [];
        list.push(value);
        found.set(candidate.spec.name, list);
        break;
      }
    }
  }

  return {
    template,
    notice: null,
    fields: specs.map((spec) => ({
      name: spec.name,
      slot: spec.slot,
      text: (found.get(spec.name) ?? []).join('\n'),
    })),
  };
}

export interface KeptFields {
  summary: string;
  decisions: string[];
  actions: string[];
  points: string[];
}

export function keepFields(template: NoteTemplateId, fieldTexts: string[]): KeptFields {
  const specs = fieldsFor(template);
  const summaries: string[] = [];
  const decisions: string[] = [];
  const actions: string[] = [];
  const points: string[] = [];
  for (let i = 0; i < specs.length && i < fieldTexts.length; i++) {
    const text = fieldTexts[i].trim();
    if (!text) continue;
    const lines = nonEmptyLines(text);
    switch (specs[i].slot) {
      case 'summary':
        summaries.push(text);
        break;
      case 'decision':
        decisions.push(...lines);
        break;
      case 'action':
        actions.push(...lines);
        break;
      case 'point':
        points.push(...lines);
        break;
    }
  }
  let summary = summaries.join('\n\n');
  if (!summary && decisions.length > 0) summary = decisions.join('\n');
  return { summary, decisions, actions, points };
}

function withoutSpeaker(line: string, specs: NoteFieldSpec[]): string {
  const trimmed = line.trim();
  const match = /^([^:]{1,40}):\s*(.+)$/.exec(trimmed);
  if (!match) return trimmed;
  const left = match[1].trim().toLowerCase();
  for (const spec of specs) {
    for (const cue of spec.cues) {
      if (left === cue || left.startsWith(cue)) return trimmed;
    }
  }
  return match[2].trim();
}

function readCue(body: string, cue: string): string | null {
  if (body.length <= cue.length) return null;
  if (!body.toLowerCase().startsWith(cue)) return null;
  const boundary = body.slice(cue.length);
  if (/^[A-Za-z0-9]/.test(boundary)) return null;
  let rest = boundary.trimStart();
  if (!rest) return null;
  if (rest.startsWith(':') || rest.startsWith('-') || rest.startsWith('—')) {
    rest = rest.slice(1).trim();
  } else if (rest.toLowerCase().startsWith('is ')) {
    rest = rest.slice(3).trim();
  } else {
    return null;
  }
  return rest || null;
}

function nonEmptyLines(raw: string): string[] {
  return raw
    .split(/\r?\n/)
    .map((line) => line.trim())
    .filter((line) => line.length > 0);
}

export interface TranscriptLine {
  id: string;
  speakerLabel: string;
  /** Local speaker id. Absent until a diarizer assigns one. Never guessed from the words. */
  speakerId?: string | null;
  text: string;
  startMs: number | null;
  endMs?: number | null;
}

export interface DesktopMeeting {
  id: string;
  title: string;
  template: NoteTemplateId;
  capturedAt: string;
  durationMs: number;
  audioPath: string;
  summary: string;
  decisions: string[];
  points: string[];
  actions: string[];
  transcript: TranscriptLine[];
  transcriptNotice: string | null;
  source: 'desktop';
}

export function meetingFromReview(input: {
  id: string;
  title: string;
  template: NoteTemplateId;
  capturedAt: string;
  durationMs: number;
  audioPath: string;
  lines: string[];
  fieldTexts: string[];
  lineStarts?: (number | null)[];
  notice: string | null;
}): DesktopMeeting {
  const kept = keepFields(input.template, input.fieldTexts);
  return {
    id: input.id,
    title: input.title.trim() || 'Desktop recording',
    template: input.template,
    capturedAt: input.capturedAt,
    durationMs: input.durationMs,
    audioPath: input.audioPath,
    summary: kept.summary,
    decisions: kept.decisions,
    points: kept.points,
    actions: kept.actions,
    transcript: input.lines
      .map((line) => line.trim())
      .filter((line) => line.length > 0)
      .map((text, index) => ({
        id: `${input.id}-line-${index + 1}`,
        speakerLabel: 'Speaker',
        text,
        startMs: input.lineStarts?.[index] ?? null,
      })),
    transcriptNotice: input.notice,
    source: 'desktop',
  };
}

export interface AskHit {
  meetingId: string;
  meetingTitle: string;
  quote: string;
  source: string;
  startMs: number | null;
  segmentId: string | null;
}

const stopWords = new Set([
  'the',
  'and',
  'for',
  'was',
  'were',
  'what',
  'who',
  'did',
  'say',
  'said',
  'about',
  'this',
  'that',
  'with',
  'from',
  'have',
  'has',
  'had',
  'you',
  'your',
  'our',
  'any',
  'how',
  'why',
  'when',
  'where',
  'meeting',
  'meetings',
]);

export function askMeetings(meetings: DesktopMeeting[], question: string, limit = 5): AskHit[] {
  const terms = questionTerms(question);
  if (terms.size === 0) return [];
  const scored: { score: number; hit: AskHit }[] = [];
  for (const meeting of meetings) {
    const consider = (
      quote: string,
      source: string,
      startMs: number | null = null,
      segmentId: string | null = null,
    ) => {
      const text = quote.trim();
      if (!text) return;
      const score = scoreText(text, terms);
      if (score <= 0) return;
      scored.push({
        score,
        hit: {
          meetingId: meeting.id,
          meetingTitle: meeting.title,
          quote: text,
          source,
          startMs,
          segmentId,
        },
      });
    };
    if (meeting.summary) consider(meeting.summary, 'Summary');
    for (const decision of meeting.decisions) consider(decision, 'Decision');
    for (const point of meeting.points) consider(point, 'Point');
    for (const action of meeting.actions) consider(action, 'Action');
    for (const segment of meeting.transcript) {
      consider(
        segment.text,
        segment.speakerLabel.trim() || 'Transcript',
        segment.startMs,
        segment.id,
      );
    }
  }
  scored.sort((a, b) => b.score - a.score);
  return scored.slice(0, limit).map((item) => item.hit);
}

function questionTerms(question: string): Set<string> {
  return new Set(
    question
      .toLowerCase()
      .split(/[^a-z0-9]+/)
      .filter((word) => word.length >= 3 && !stopWords.has(word)),
  );
}

function scoreText(text: string, terms: Set<string>): number {
  const words = new Set(
    text
      .toLowerCase()
      .split(/[^a-z0-9]+/)
      .filter((word) => word.length > 0),
  );
  let score = 0;
  for (const term of terms) {
    if (words.has(term)) score += 1;
  }
  if (score === terms.size && terms.size > 1) score += 1;
  return score;
}

export type TranscriptErrorCode = 'silence' | 'failed' | 'unsupported';

export interface TranscriptResult {
  lines: { startMs: number; endMs: number; text: string }[];
  error: TranscriptErrorCode | null;
  notice: string | null;
}

export function transcriptNotice(error: TranscriptErrorCode | null): string | null {
  switch (error) {
    case 'silence':
      return 'No speech was heard. The audio file was kept.';
    case 'failed':
      return 'Transcription failed. The audio file was kept.';
    case 'unsupported':
      return 'This device cannot transcribe on its own yet. The audio file was kept.';
    default:
      return null;
  }
}

export interface SpeechDecoder {
  decode(audioPath: string): Promise<{ startMs: number; endMs: number; text: string }[] | null>;
}

/** This desktop build has no speech model. The file stays on the computer. */
export const unavailableDecoder: SpeechDecoder = {
  async decode() {
    return null;
  },
};

export interface FileStat {
  byteLength(audioPath: string): Promise<number | null>;
}

export async function transcribeFile(
  audioPath: string,
  files: FileStat,
  decoder: SpeechDecoder = unavailableDecoder,
  log: (code: TranscriptErrorCode) => void = () => undefined,
): Promise<TranscriptResult> {
  try {
    const size = await files.byteLength(audioPath);
    if (size == null) {
      log('failed');
      return resultFor('failed');
    }
    if (size === 0) {
      log('silence');
      return resultFor('silence');
    }
    const lines = await decoder.decode(audioPath);
    if (lines == null) {
      log('unsupported');
      return resultFor('unsupported');
    }
    const spoken = lines.filter((line) => line.text.trim().length > 0);
    if (spoken.length === 0) {
      log('silence');
      return resultFor('silence');
    }
    return { lines: spoken, error: null, notice: null };
  } catch {
    log('failed');
    return resultFor('failed');
  }
}

function resultFor(error: TranscriptErrorCode): TranscriptResult {
  return { lines: [], error, notice: transcriptNotice(error) };
}

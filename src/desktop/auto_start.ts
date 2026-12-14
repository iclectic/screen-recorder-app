/**
 * Offer to record when a known meeting app has the microphone during a
 * calendar event. Automatic start is off until the person turns it on.
 * Nothing here joins a call.
 */

export const offerLabel = 'Start Nimiteim?';

/** How long the room must stay quiet before the take stops into review. */
export const silenceStretchSeconds = 30;

/** An event counts as starting or just started inside this window. */
const earlyMs = 2 * 60 * 1000;
const lateMs = 10 * 60 * 1000;

const knownMeetingApps = ['zoom', 'google meet', 'microsoft teams', 'teams', 'meet'];

export interface AutoStartSettings {
  /** When on, a countdown runs before any audio is kept. Off by default. */
  automatic: boolean;
  /** In person, with no call app. Off by default. Always uses the countdown. */
  inPerson: boolean;
  /** App names that never trigger an offer, even if they are known meeting apps. */
  excludedApps: string[];
  countdownSeconds: number;
}

export function defaultAutoStartSettings(): AutoStartSettings {
  return {
    automatic: false,
    inPerson: false,
    excludedApps: [],
    countdownSeconds: 5,
  };
}

export interface CalendarMoment {
  title: string;
  startsAt: number;
}

export interface CallSignal {
  micApp: string | null;
  event: CalendarMoment | null;
  now: number;
}

export type WatchPhase = 'idle' | 'prompt' | 'countdown' | 'recording' | 'review';

export interface WatchState {
  phase: WatchPhase;
  appName: string | null;
  eventTitle: string | null;
  countdownRemaining: number | null;
  audioPath: string | null;
}

export function idleWatch(): WatchState {
  return {
    phase: 'idle',
    appName: null,
    eventTitle: null,
    countdownRemaining: null,
    audioPath: null,
  };
}

export function isKnownMeetingApp(appName: string): boolean {
  const name = appName.trim().toLowerCase();
  if (!name) return false;
  return knownMeetingApps.some((known) => name.includes(known));
}

export function isExcluded(appName: string, excludedApps: string[]): boolean {
  const name = appName.trim().toLowerCase();
  if (!name) return false;
  return excludedApps.some((entry) => {
    const excluded = entry.trim().toLowerCase();
    return excluded.length > 0 && (name.includes(excluded) || excluded.includes(name));
  });
}

export function eventIsCurrent(event: CalendarMoment, now: number): boolean {
  return now >= event.startsAt - earlyMs && now <= event.startsAt + lateMs;
}

/** Decide whether to ask, count down, or stay quiet. Does not open a file. */
export function watchCall(settings: AutoStartSettings, signal: CallSignal): WatchState {
  if (!signal.event || !eventIsCurrent(signal.event, signal.now)) return idleWatch();
  const app = signal.micApp?.trim() ?? '';
  if (app && isExcluded(app, settings.excludedApps)) return idleWatch();
  if (app && isKnownMeetingApp(app)) {
    return settings.automatic
      ? countdownState(settings, app, signal.event.title)
      : promptState(app, signal.event.title);
  }
  if (!app && settings.inPerson) return countdownState(settings, null, signal.event.title);
  return idleWatch();
}

export function ignorePrompt(state: WatchState): WatchState {
  if (state.phase !== 'prompt') return state;
  return idleWatch();
}

/** One tap on the offer starts. The audio file is still unopened. */
export function acceptPrompt(state: WatchState): WatchState {
  if (state.phase !== 'prompt') return state;
  return { ...state, phase: 'recording', countdownRemaining: null, audioPath: null };
}

export function tickCountdown(state: WatchState): WatchState {
  if (state.phase !== 'countdown' || state.countdownRemaining == null) return state;
  if (state.countdownRemaining <= 1) {
    return { ...state, phase: 'recording', countdownRemaining: 0, audioPath: null };
  }
  return { ...state, countdownRemaining: state.countdownRemaining - 1 };
}

export function cancelCountdown(state: WatchState): WatchState {
  if (state.phase !== 'countdown') return state;
  return idleWatch();
}

/**
 * A quiet stretch stops into review and keeps the file.
 * It does not discard.
 */
export function applySilence(
  state: WatchState,
  silentSeconds: number,
): { state: WatchState; discard: boolean } {
  if (state.phase !== 'recording' || silentSeconds < silenceStretchSeconds) {
    return { state, discard: false };
  }
  return { state: { ...state, phase: 'review' }, discard: false };
}

/** Audio is written only after the countdown has finished or the person tapped Start. */
export async function keepAudioIfRecording(
  state: WatchState,
  id: string,
  bytes: Uint8Array,
  files: { write(id: string, bytes: Uint8Array): Promise<string> },
): Promise<string | null> {
  if (state.phase !== 'recording' && state.phase !== 'review') return null;
  if (state.audioPath) return state.audioPath;
  return files.write(id, bytes);
}

export function trackSilence(silentFor: number, level: number, threshold: number, elapsedSeconds: number): number {
  if (level < threshold) return silentFor + elapsedSeconds;
  return 0;
}

function promptState(appName: string, eventTitle: string): WatchState {
  return {
    phase: 'prompt',
    appName,
    eventTitle,
    countdownRemaining: null,
    audioPath: null,
  };
}

function countdownState(settings: AutoStartSettings, appName: string | null, eventTitle: string): WatchState {
  return {
    phase: 'countdown',
    appName,
    eventTitle,
    countdownRemaining: settings.countdownSeconds,
    audioPath: null,
  };
}

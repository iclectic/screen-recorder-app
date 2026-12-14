export interface ReplayCue {
  audioPath: string;
  startMs: number;
}

export function isLocalRecording(path: string): boolean {
  const lower = path.trim().toLowerCase();
  if (!lower) return false;
  return !lower.startsWith('http://') && !lower.startsWith('https://');
}

/** Where to put playback for an Ask hit. The file stays on this computer. */
export function replayFromAskHit(audioPath: string, startMs: number | null): ReplayCue | null {
  if (!isLocalRecording(audioPath)) return null;
  if (startMs == null || startMs < 0) return null;
  return { audioPath: audioPath.trim(), startMs };
}

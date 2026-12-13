/** A window or screen the person picked. Capture never adds a call participant. */
export interface CaptureSource {
  id: string;
  name: string;
}

/**
 * The recording uses the window the person selected.
 * A missing id does not fall back to another window.
 */
export function chooseCaptureSource(
  sources: CaptureSource[],
  selectedId: string,
): CaptureSource | null {
  if (!selectedId) return null;
  return sources.find((source) => source.id === selectedId) ?? null;
}

/** What Electron is asked to capture. There is no participant list. */
export function captureRequest(source: CaptureSource): {
  video: CaptureSource;
  audio: 'loopback';
} {
  return { video: source, audio: 'loopback' };
}

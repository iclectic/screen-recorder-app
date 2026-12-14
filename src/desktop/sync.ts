export interface DeviceSync {
  enabled: boolean;
}

export function defaultSync(): DeviceSync {
  return { enabled: false };
}

export function syncNotice(sync: DeviceSync): string {
  return sync.enabled
    ? 'Sync is on. This build cannot encrypt the note, so the server can read it.'
    : 'Sync is off. Notes stay on this device.';
}

/** Sends notes only when sync is on. The off state does not call [upload]. */
export function publishKeptNotes(sync: DeviceSync, noteCount: number, upload?: () => void): void {
  if (!sync.enabled || noteCount === 0) return;
  upload?.();
}

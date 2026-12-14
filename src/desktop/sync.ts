import type { SealedNote } from './seal';

export interface DeviceSync {
  enabled: boolean;
  passphraseReady: boolean;
}

export function defaultSync(): DeviceSync {
  return { enabled: false, passphraseReady: false };
}

export function syncNotice(sync: DeviceSync): string {
  if (!sync.enabled) return 'Sync is off. Notes stay on this device.';
  if (!sync.passphraseReady) {
    return 'Sync is on. Set a sync passphrase to lock the note before it leaves this device.';
  }
  return 'Sync is on. The note is locked on this device before it is sent. The server stores that locked copy and cannot read it.';
}

export function validateSyncPassphrase(value: string, confirm: string): string | null {
  if (value.length < 8) return 'Use at least 8 characters.';
  if (value !== confirm) return 'The two passphrases do not match.';
  return null;
}

/** A readable note is never uploaded. */
export function publishKeptNotes(sync: DeviceSync, noteCount: number, upload?: () => void): void {
  if (!sync.enabled || noteCount === 0 || upload == null) return;
}

/**
 * Sends locked notes only when sync is on, a passphrase is set, and someone is signed in.
 * A signed-out computer keeps the locked copy and does not call [upload].
 */
export function publishSealedNotes(
  sync: DeviceSync,
  signedIn: boolean,
  notes: SealedNote[],
  upload?: (note: SealedNote) => void,
): number {
  if (!sync.enabled || !sync.passphraseReady || !signedIn || notes.length === 0 || upload == null) {
    return 0;
  }
  for (const note of notes) upload(note);
  return notes.length;
}

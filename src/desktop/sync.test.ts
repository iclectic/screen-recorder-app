import assert from 'node:assert/strict';
import test from 'node:test';

import type { SealedNote } from './seal';
import { defaultSync, publishKeptNotes, publishSealedNotes, syncNotice, validateSyncPassphrase } from './sync';

const sealed: SealedNote = {
  meetingId: 'm1',
  revision: 1,
  kdf: 'pbkdf2-sha256',
  iterations: 1000,
  salt: 'c2FsdA==',
  box: 'Y2lwaGVy',
};

test('sync off does not upload', () => {
  const sync = defaultSync();
  assert.equal(sync.enabled, false);
  assert.match(syncNotice(sync), /stay on this device/);
  let uploads = 0;
  publishKeptNotes(sync, 1, () => {
    uploads += 1;
  });
  publishSealedNotes(sync, true, [sealed], () => {
    uploads += 1;
  });
  assert.equal(uploads, 0);
});

test('sync on without a passphrase does not upload', () => {
  const sync = { enabled: true, passphraseReady: false };
  assert.match(syncNotice(sync), /Set a sync passphrase/);
  let uploads = 0;
  publishSealedNotes(sync, true, [sealed], () => {
    uploads += 1;
  });
  assert.equal(uploads, 0);
});

test('a locked note is sent only when someone is signed in', () => {
  const sync = { enabled: true, passphraseReady: true };
  assert.match(syncNotice(sync), /cannot read it/);
  let uploads = 0;
  assert.equal(
    publishSealedNotes(sync, false, [sealed], () => {
      uploads += 1;
    }),
    0,
  );
  assert.equal(uploads, 0);
  assert.equal(
    publishSealedNotes(sync, true, [sealed], () => {
      uploads += 1;
    }),
    1,
  );
  assert.equal(uploads, 1);
  assert.equal(validateSyncPassphrase('short', 'short'), 'Use at least 8 characters.');
  assert.equal(validateSyncPassphrase('correct horse', 'other horse'), 'The two passphrases do not match.');
  assert.equal(validateSyncPassphrase('correct horse', 'correct horse'), null);
});

import assert from 'node:assert/strict';
import test from 'node:test';

import { defaultSync, publishKeptNotes, syncNotice } from './sync';

test('sync off does not upload', () => {
  const sync = defaultSync();
  assert.equal(sync.enabled, false);
  assert.match(syncNotice(sync), /stay on this device/);
  let uploads = 0;
  publishKeptNotes(sync, 1, () => {
    uploads += 1;
  });
  assert.equal(uploads, 0);
});

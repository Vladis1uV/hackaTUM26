import { test } from 'node:test';
import assert from 'node:assert/strict';
import { apiLevel, dumpFacts, emulatorTargets, installOutcome, installProblem, isEmulatorSerial } from './system-run-lib.mjs';

test('apiLevel reads the bracketed API, not the release number', () => {
  assert.equal(apiLevel('6.0.0(20)'), 20);
  assert.equal(apiLevel(20), 20);
  assert.equal(apiLevel('20'), 20);
  assert.equal(apiLevel('6.0.0'), undefined);
  assert.equal(apiLevel(undefined), undefined);
});

test('only a local port counts as the emulator', () => {
  assert.equal(isEmulatorSerial('127.0.0.1:5555'), true);
  assert.equal(isEmulatorSerial('localhost:5557'), true);
  assert.equal(isEmulatorSerial('PHONE0123456789X'), false);
  assert.equal(isEmulatorSerial('192.168.1.5:5555'), false);
});

test('emulatorTargets keeps the emulators from hdc list targets', () => {
  assert.deepEqual(emulatorTargets('127.0.0.1:5555\nPHONE0123456789X\n'), ['127.0.0.1:5555']);
  assert.deepEqual(emulatorTargets('[Empty]\n'), []);
});

test('installOutcome explains a sign mismatch and does not hide other errors', () => {
  assert.equal(installOutcome('install bundle successfully.\nAppMod finish').ok, true);
  const mismatch = installOutcome('error: failed to install bundle.\ncode:9568332\nerror: install sign info inconsistent.');
  assert.equal(mismatch.ok, false);
  assert.equal(mismatch.code, '9568332');
  assert.match(mismatch.message, /uninstall/);
  const other = installOutcome('error: failed to install bundle.\ncode:9568289\nerror: install failed due to grant request permissions failed.');
  assert.equal(other.code, '9568289');
  assert.match(other.message, /grant request permissions/);
});

test('dumpFacts reads the system flag and the requested permissions', () => {
  const dump = '{"applicationInfo": {"isSystemApp": true}, "reqPermissions": ["ohos.permission.READ_IMAGEVIDEO"]}';
  assert.deepEqual(dumpFacts(dump, ['ohos.permission.READ_IMAGEVIDEO']), { systemApp: true, missing: [] });
  assert.deepEqual(dumpFacts('"isSystemApp": false', ['ohos.permission.READ_IMAGEVIDEO']),
    { systemApp: false, missing: ['ohos.permission.READ_IMAGEVIDEO'] });
});

test('installProblem refuses a system app without the gallery permission', () => {
  assert.equal(installProblem({ systemApp: true, missing: [] }), '');
  assert.match(installProblem({ systemApp: false, missing: [] }), /not a system app/);
  const noGallery = installProblem(dumpFacts('{"isSystemApp": true, "reqPermissions": []}', ['ohos.permission.READ_IMAGEVIDEO']));
  assert.match(noGallery, /READ_IMAGEVIDEO/);
  assert.match(noGallery, /--skip-build/);
});

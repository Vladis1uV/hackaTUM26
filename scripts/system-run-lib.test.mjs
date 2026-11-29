// Checks of the decisions the system-run script makes without a device.
// Run with: node --test scripts/

import assert from 'node:assert/strict';
import { test } from 'node:test';
import {
  apiLevel,
  isEmulatorSerial,
  listedTargets,
  parseArgs,
  readBundleDump,
  readInstallOutput,
  readLaunchOutput,
  scratchBuildProfile,
} from './system-run-lib.mjs';

test('defaults: the emulator serial and system_basic', () => {
  const options = parseArgs([], {});
  assert.equal(options.serial, '127.0.0.1:5555');
  assert.equal(options.apl, 'system_basic');
  assert.equal(options.forceDevice, false);
  assert.equal(options.error, undefined);
});

test('arguments win over the environment, the environment over the defaults', () => {
  assert.equal(parseArgs([], { HDC_SERIAL: '127.0.0.1:5557' }).serial, '127.0.0.1:5557');
  assert.equal(parseArgs(['--serial', '127.0.0.1:5559'], { HDC_SERIAL: '127.0.0.1:5557' }).serial, '127.0.0.1:5559');
  assert.equal(parseArgs([], { CHALLENGE_REPO: '/c' }).challengeRepo, '/c');
  assert.equal(parseArgs(['--challenge-repo', '/d'], { CHALLENGE_REPO: '/c' }).challengeRepo, '/d');
});

test('flags, a missing value, an unknown argument and an unknown APL', () => {
  const options = parseArgs(['--force-device', '--skip-build', '--apl', 'system_core'], {});
  assert.deepEqual([options.forceDevice, options.skipBuild, options.apl], [true, true, 'system_core']);
  assert.match(parseArgs(['--serial'], {}).error, /--serial needs a value/);
  assert.match(parseArgs(['--serial', '--force-device'], {}).error, /--serial needs a value/);
  assert.match(parseArgs(['--phone'], {}).error, /Unknown argument: --phone/);
  assert.match(parseArgs(['--apl', 'normal'], {}).error, /--apl must be one of/);
});

test('only a local port counts as the emulator', () => {
  assert.equal(isEmulatorSerial('127.0.0.1:5555'), true);
  assert.equal(isEmulatorSerial('localhost:5557'), true);
  assert.equal(isEmulatorSerial('23E0224A13000123'), false);
  assert.equal(isEmulatorSerial('192.168.1.20:5555'), false);
  assert.equal(isEmulatorSerial('127.0.0.1'), false);
});

test('the API level comes from the number in parentheses, not the version', () => {
  assert.equal(apiLevel('6.0.0(20)'), 20);
  assert.equal(apiLevel(20), 20);
  assert.equal(apiLevel('20'), 20);
  assert.equal(apiLevel('6.0.0'), undefined);
  assert.equal(apiLevel(undefined), undefined);
});

test('the scratch build profile carries the API level the signer reads', () => {
  const product = JSON.parse(scratchBuildProfile(20)).app.products[0];
  assert.equal(product.compileSdkVersion, 20);
  assert.equal(product.compatibleSdkVersion, 20);
});

test('install output: success, the sign-info conflict, anything else', () => {
  assert.deepEqual(readInstallOutput('[Info]App install path:/x.hap msg:install bundle successfully.\nAppMod finish'),
    { ok: true });
  const conflict = readInstallOutput('msg:error: failed to install bundle. code:9568332 error: install sign info inconsistent.');
  assert.equal(conflict.ok, false);
  assert.match(conflict.message, /9568332/);
  assert.match(conflict.message, /wipes the app data/);
  const other = readInstallOutput('msg:error: failed to install bundle. code:9568289 error: grant request permissions failed.');
  assert.equal(other.ok, false);
  assert.match(other.message, /9568289/);
});

test('launch output', () => {
  assert.deepEqual(readLaunchOutput('start ability successfully.'), { ok: true });
  assert.equal(readLaunchOutput('error: ability not found').ok, false);
});

test('bundle dump: system app and requested permission', () => {
  const dump = '{\n "isSystemApp": true,\n "reqPermissions": [\n  "ohos.permission.INTERNET",\n' +
    '  "ohos.permission.READ_IMAGEVIDEO"\n ]\n}';
  assert.deepEqual(readBundleDump(dump, 'ohos.permission.READ_IMAGEVIDEO'), { systemApp: true, permissionRequested: true });
  assert.deepEqual(readBundleDump('"isSystemApp": false, "ohos.permission.INTERNET"', 'ohos.permission.READ_IMAGEVIDEO'),
    { systemApp: false, permissionRequested: false });
});

test('hdc list targets', () => {
  assert.deepEqual(listedTargets('127.0.0.1:5555\n23E0224A13000123\n'), ['127.0.0.1:5555', '23E0224A13000123']);
  assert.deepEqual(listedTargets('[Empty]\n'), []);
});

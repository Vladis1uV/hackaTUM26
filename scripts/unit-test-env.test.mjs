// Checks of the environment the unit-test runner hands to hvigor.
// Run with: node --test scripts/

import assert from 'node:assert/strict';
import { test } from 'node:test';
import { chooseDevEcoHome, fillFromDevEco } from './unit-test-env.mjs';

const MAC_HOME = '/Applications/DevEco-Studio.app/Contents';

test('an explicit DEVECO_HOME is used even when hvigorw is already on PATH', () => {
  const choice = chooseDevEcoHome({
    explicitHome: '/opt/deveco', explicitHomeValid: true, hvigorOnPath: true, defaultHome: MAC_HOME,
  });
  assert.deepEqual(choice, { home: '/opt/deveco' });
});

test('an explicit DEVECO_HOME wins over the default installation', () => {
  const choice = chooseDevEcoHome({
    explicitHome: '/opt/deveco', explicitHomeValid: true, hvigorOnPath: false, defaultHome: MAC_HOME,
  });
  assert.deepEqual(choice, { home: '/opt/deveco' });
});

test('a DEVECO_HOME that is not an installation is an error, not silently ignored', () => {
  const choice = chooseDevEcoHome({
    explicitHome: '/nowhere', explicitHomeValid: false, hvigorOnPath: true, defaultHome: MAC_HOME,
  });
  assert.equal(choice.home, undefined);
  assert.match(choice.error, /DEVECO_HOME is set to \/nowhere/);
});

test('a shell that finds hvigorw is still filled from the default installation', () => {
  assert.deepEqual(chooseDevEcoHome({ hvigorOnPath: true, defaultHome: MAC_HOME }), { home: MAC_HOME });
});

test('a shell that finds hvigorw on a machine with no known installation is left alone', () => {
  assert.deepEqual(chooseDevEcoHome({ hvigorOnPath: true, defaultHome: undefined }), {});
});

test('without hvigorw on PATH the default installation is used', () => {
  assert.deepEqual(chooseDevEcoHome({ hvigorOnPath: false, defaultHome: MAC_HOME }), { home: MAC_HOME });
});

test('without hvigorw and without an installation there is an error', () => {
  const choice = chooseDevEcoHome({ hvigorOnPath: false, defaultHome: undefined });
  assert.match(choice.error, /not on PATH/);
});

test('missing settings are filled on macOS', () => {
  const env = fillFromDevEco({ PATH: '/usr/bin' }, MAC_HOME, 'darwin');
  assert.equal(env.DEVECO_SDK_HOME, `${MAC_HOME}/sdk`);
  assert.equal(env.JAVA_HOME, `${MAC_HOME}/jbr/Contents/Home`);
  assert.equal(env.PATH, ['/usr/bin', `${MAC_HOME}/tools/hvigor/bin`, `${MAC_HOME}/tools/ohpm/bin`,
    `${MAC_HOME}/tools/node/bin`, `${MAC_HOME}/jbr/Contents/Home/bin`].join(':'));
});

test('a shell with only hvigorw on PATH still gets the SDK and Java settings', () => {
  const env = fillFromDevEco({ PATH: `${MAC_HOME}/tools/hvigor/bin:/usr/bin` }, MAC_HOME, 'darwin');
  assert.equal(env.DEVECO_SDK_HOME, `${MAC_HOME}/sdk`);
  assert.equal(env.JAVA_HOME, `${MAC_HOME}/jbr/Contents/Home`);
  // The folder that was already there is not added a second time.
  assert.equal(env.PATH.split(':').filter((dir) => dir === `${MAC_HOME}/tools/hvigor/bin`).length, 1);
});

test('settings the caller supplied are kept', () => {
  const env = fillFromDevEco({ PATH: '/my/tools', DEVECO_SDK_HOME: '/my/sdk', JAVA_HOME: '/my/java' }, MAC_HOME,
    'darwin');
  assert.equal(env.DEVECO_SDK_HOME, '/my/sdk');
  assert.equal(env.JAVA_HOME, '/my/java');
  assert.equal(env.PATH.split(':')[0], '/my/tools');
});

test('the caller\'s environment object is not changed', () => {
  const original = { PATH: '/usr/bin' };
  fillFromDevEco(original, MAC_HOME, 'darwin');
  assert.deepEqual(original, { PATH: '/usr/bin' });
});

test('Windows uses its own layout, separator and the existing Path key', () => {
  const home = 'C:\\Program Files\\Huawei\\DevEco Studio';
  const env = fillFromDevEco({ Path: 'C:\\Windows' }, home, 'win32');
  assert.equal(env.PATH, undefined);
  assert.equal(env.Path, ['C:\\Windows', `${home}\\tools\\hvigor\\bin`, `${home}\\tools\\ohpm\\bin`,
    `${home}\\tools\\node`, `${home}\\jbr\\bin`].join(';'));
  assert.equal(env.JAVA_HOME, `${home}\\jbr`);
  assert.equal(env.DEVECO_SDK_HOME, `${home}\\sdk`);
});

test('Linux uses the plain jbr folder', () => {
  const env = fillFromDevEco({ PATH: '/usr/bin' }, '/opt/deveco', 'linux');
  assert.equal(env.JAVA_HOME, '/opt/deveco/jbr');
});

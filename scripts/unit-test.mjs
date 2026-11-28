#!/usr/bin/env node
// Runs the local unit tests under entry/src/test/ and fails when a test fails.
//
// `hvigorw test` on its own prints "BUILD SUCCESSFUL" and exits with 0 even when a test
// fails, so this script reads the result file hvigor writes and sets the exit code from it.
//
// Usage: node scripts/unit-test.mjs
// DEVECO_HOME may point at the DevEco Studio installation. It is used whenever it is set, to fill
// in whatever the shell is missing (PATH entries, DEVECO_SDK_HOME, JAVA_HOME).

import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync, rmSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { chooseDevEcoHome, fillFromDevEco } from './unit-test-env.mjs';
import { judgeResults } from './unit-test-result.mjs';

const MODULE = 'entry';
const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const resultFile = join(projectRoot, MODULE, '.test', 'default', 'intermediates', 'test', 'coverage_data',
  'test_result.txt');
const isWindows = process.platform === 'win32';

function isDevEcoHome(home) {
  return existsSync(join(home, 'tools', 'hvigor', 'bin'));
}

function defaultDevEcoHome() {
  const candidates = [];
  if (process.platform === 'darwin') {
    candidates.push('/Applications/DevEco-Studio.app/Contents');
  } else if (isWindows) {
    candidates.push('C:\\Program Files\\Huawei\\DevEco Studio', 'D:\\Program Files\\Huawei\\DevEco Studio');
  }
  return candidates.find(isDevEcoHome);
}

function onPath(command) {
  const probe = spawnSync(isWindows ? 'where' : 'which', [command], { encoding: 'utf8' });
  return probe.status === 0;
}

/** The environment hvigor needs; see unit-test-env.mjs for the rules. */
function buildEnvironment() {
  const env = { ...process.env };
  // The date tests cover a daylight-saving gap; a fixed zone makes every machine test the same gap.
  if (!env.TZ) {
    env.TZ = 'Europe/Berlin';
  }
  const explicitHome = env.DEVECO_HOME;
  const choice = chooseDevEcoHome({
    explicitHome,
    explicitHomeValid: explicitHome ? isDevEcoHome(explicitHome) : false,
    hvigorOnPath: onPath('hvigorw'),
    defaultHome: defaultDevEcoHome(),
  });
  if (choice.error) {
    console.error(`unit-test: ${choice.error}`);
    console.error('unit-test: set DEVECO_HOME to the DevEco Studio installation (on macOS the Contents folder).');
    process.exit(2);
  }
  return choice.home ? fillFromDevEco(env, choice.home, process.platform) : env;
}

// A result file from an earlier run must never be read as the result of this one.
rmSync(resultFile, { force: true });

const run = spawnSync('hvigorw', ['test', '-p', `module=${MODULE}@default`, '-p', 'product=default', '--no-daemon'], {
  cwd: projectRoot,
  env: buildEnvironment(),
  stdio: 'inherit',
  shell: isWindows,
});

if (run.error) {
  console.error(`unit-test: could not start hvigorw: ${run.error.message}`);
  process.exit(2);
}
if (run.status !== 0) {
  console.error(`unit-test: hvigorw exited with ${run.status}; the tests did not complete.`);
  process.exit(run.status ?? 2);
}
if (!existsSync(resultFile)) {
  console.error(`unit-test: no result file at ${resultFile}; the tests did not run.`);
  process.exit(2);
}

const verdict = judgeResults(readFileSync(resultFile, 'utf8'));
for (const line of verdict.lines) {
  console.log(`unit-test: ${line}`);
}
process.exit(verdict.ok ? 0 : 1);

#!/usr/bin/env node
// Runs the local unit tests under entry/src/test/ and fails when a test fails.
//
// `hvigorw test` on its own prints "BUILD SUCCESSFUL" and exits with 0 even when a test
// fails, so this script reads the result file hvigor writes and sets the exit code from it.
//
// Usage: node scripts/unit-test.mjs
// DEVECO_HOME may point at the DevEco Studio installation if it is not in the default place.

import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync, rmSync } from 'node:fs';
import { delimiter, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { judgeResults } from './unit-test-result.mjs';

const MODULE = 'entry';
const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const resultFile = join(projectRoot, MODULE, '.test', 'default', 'intermediates', 'test', 'coverage_data',
  'test_result.txt');
const isWindows = process.platform === 'win32';

function devEcoHomes() {
  const homes = [];
  if (process.env.DEVECO_HOME) {
    homes.push(process.env.DEVECO_HOME);
  }
  if (process.platform === 'darwin') {
    homes.push('/Applications/DevEco-Studio.app/Contents');
  } else if (isWindows) {
    homes.push('C:\\Program Files\\Huawei\\DevEco Studio', 'D:\\Program Files\\Huawei\\DevEco Studio');
  }
  return homes.filter((home) => existsSync(join(home, 'tools', 'hvigor', 'bin')));
}

function onPath(command) {
  const probe = spawnSync(isWindows ? 'where' : 'which', [command], { encoding: 'utf8' });
  return probe.status === 0;
}

/** The environment hvigor needs; uses the DevEco Studio installation when the shell is not set up. */
function buildEnvironment() {
  const env = { ...process.env };
  // The date tests cover a daylight-saving gap; a fixed zone makes every machine test the same gap.
  if (!env.TZ) {
    env.TZ = 'Europe/Berlin';
  }
  if (onPath('hvigorw')) {
    return env;
  }
  const home = devEcoHomes()[0];
  if (!home) {
    console.error('unit-test: hvigorw is not on PATH and DevEco Studio was not found.');
    console.error('unit-test: set DEVECO_HOME to the DevEco Studio installation (on macOS the Contents folder).');
    process.exit(2);
  }
  const javaHome = process.platform === 'darwin' ? join(home, 'jbr', 'Contents', 'Home') : join(home, 'jbr');
  const pathKey = Object.keys(env).find((key) => key.toUpperCase() === 'PATH') ?? 'PATH';
  const nodeBin = isWindows ? join(home, 'tools', 'node') : join(home, 'tools', 'node', 'bin');
  env[pathKey] = [join(home, 'tools', 'hvigor', 'bin'), join(home, 'tools', 'ohpm', 'bin'), nodeBin,
    join(javaHome, 'bin'), env[pathKey] ?? ''].join(delimiter);
  env.DEVECO_SDK_HOME = env.DEVECO_SDK_HOME ?? join(home, 'sdk');
  env.JAVA_HOME = env.JAVA_HOME ?? javaHome;
  return env;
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

#!/usr/bin/env node
// Builds the app, signs it as a system app and runs it on the DevEco emulator.
//
// Usage: node scripts/system-run.mjs [--serial 127.0.0.1:5555] [--challenge-repo <dir>]
//          [--apl system_basic|system_core] [--skip-build] [--no-launch] [--force-device]
//
// Environment instead of flags: OHOS_EMULATOR_SERIAL, HACKATUM_CHALLENGE_REPO, DEVECO_HOME.
// The signing helper is skills/ohos-system-app-dev/scripts/system-app-sign.mjs from the
// challenge repository; its key material comes from the SDK. Nothing is written to the repo
// except the normal build output. See docs/build-system-app.md.

import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, statSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { chooseDevEcoHome, fillFromDevEco } from './unit-test-env.mjs';
import { apiLevel, dumpFacts, emulatorTargets, installOutcome, installProblem, isEmulatorSerial } from './system-run-lib.mjs';

const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const UNSIGNED_HAP = join(projectRoot, 'entry', 'build', 'default', 'outputs', 'default', 'entry-default-unsigned.hap');
const SIGNER = join('skills', 'ohos-system-app-dev', 'scripts', 'system-app-sign.mjs');
const ABILITY = 'EntryAbility';
const REQUIRED_PERMISSIONS = ['ohos.permission.READ_IMAGEVIDEO', 'ohos.permission.READ_CALL_LOG',
  'ohos.permission.WRITE_CALL_LOG', 'ohos.permission.GRANT_SENSITIVE_PERMISSIONS', 'ohos.permission.WRITE_IMAGEVIDEO',
  'ohos.permission.READ_WRITE_DOWNLOAD_DIRECTORY'];

function step(text) {
  console.log(`\n== ${text}`);
}

function stop(text, code = 1) {
  console.error(`system-run: ${text}`);
  process.exit(code);
}

function parseArgs(argv) {
  const options = {
    serial: process.env.OHOS_EMULATOR_SERIAL,
    challengeRepo: process.env.HACKATUM_CHALLENGE_REPO,
    // system_core: the app grants itself the call-log permissions (T-601).
    apl: 'system_core',
    build: true,
    launch: true,
    forceDevice: false,
  };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    const value = () => {
      if (i + 1 >= argv.length) stop(`${arg} needs a value`);
      return argv[++i];
    };
    if (arg === '--serial') options.serial = value();
    else if (arg === '--challenge-repo') options.challengeRepo = value();
    else if (arg === '--apl') options.apl = value();
    else if (arg === '--skip-build') options.build = false;
    else if (arg === '--no-launch') options.launch = false;
    else if (arg === '--force-device') options.forceDevice = true;
    else if (arg === '--help' || arg === '-h') {
      console.log(readFileSync(fileURLToPath(import.meta.url), 'utf8').split('\n').slice(1, 11)
        .map((line) => line.replace(/^\/\/ ?/, '')).join('\n'));
      process.exit(0);
    } else stop(`unknown argument ${arg} (see --help)`);
  }
  if (!['system_basic', 'system_core'].includes(options.apl)) stop('--apl must be system_basic or system_core');
  return options;
}

function devEcoHome() {
  const candidates = process.platform === 'darwin' ? ['/Applications/DevEco-Studio.app/Contents'] :
    ['C:\\Program Files\\Huawei\\DevEco Studio', 'D:\\Program Files\\Huawei\\DevEco Studio'];
  const isHome = (home) => existsSync(join(home, 'tools', 'hvigor', 'bin'));
  const explicitHome = process.env.DEVECO_HOME;
  const choice = chooseDevEcoHome({
    explicitHome,
    explicitHomeValid: explicitHome ? isHome(explicitHome) : false,
    hvigorOnPath: false,
    defaultHome: candidates.find(isHome),
  });
  if (choice.error || !choice.home) stop(`${choice.error ?? 'DevEco Studio not found'}; set DEVECO_HOME.`, 2);
  return choice.home;
}

function run(command, args, env, quiet = false) {
  const result = spawnSync(command, args, { cwd: projectRoot, env, encoding: 'utf8', maxBuffer: 64 * 1024 * 1024 });
  if (result.error) stop(`could not run ${command}: ${result.error.message}`, 2);
  const output = `${result.stdout ?? ''}${result.stderr ?? ''}`;
  if (!quiet && output.trim()) console.log(output.trim().split('\n').slice(-15).join('\n'));
  return { status: result.status, output };
}

function readJson5(path) {
  // The project's json5 files hold no comments inside strings, so stripping comments and
  // trailing commas is enough to parse them.
  const text = readFileSync(path, 'utf8').replace(/\/\*[\s\S]*?\*\//g, '').replace(/^\s*\/\/.*$/gm, '')
    .replace(/,(\s*[}\]])/g, '$1');
  return JSON.parse(text);
}

const options = parseArgs(process.argv.slice(2));
const home = devEcoHome();
// SLEEPINGPHONE_SYSTEM_BUILD makes entry/hvigorfile.ts add the gallery permission, which only
// the system build may request.
const env = { ...fillFromDevEco({ ...process.env }, home, process.platform), SLEEPINGPHONE_SYSTEM_BUILD: '1' };
const sdk = join(home, 'sdk', 'default', 'openharmony');
const hdc = join(sdk, 'toolchains', process.platform === 'win32' ? 'hdc.exe' : 'hdc');
const javaHome = process.platform === 'darwin' ? join(home, 'jbr', 'Contents', 'Home') : join(home, 'jbr');
const exe = process.platform === 'win32' ? '.exe' : '';
const bundle = readJson5(join(projectRoot, 'AppScope', 'app.json5')).app?.bundleName;
if (!bundle) stop('AppScope/app.json5 has no bundleName', 2);

// 1. Target: the emulator only, unless told otherwise.
step('Target');
if (!existsSync(hdc)) stop(`hdc not found at ${hdc}`, 2);
if (!options.serial) {
  const found = emulatorTargets(run(hdc, ['list', 'targets'], env, true).output);
  if (found.length !== 1) {
    stop(found.length === 0 ? 'no emulator is connected; start one (devecocli emulator start) or pass --serial.' :
      `several emulators are connected (${found.join(', ')}); pass --serial.`);
  }
  options.serial = found[0];
}
if (!isEmulatorSerial(options.serial) && !options.forceDevice) {
  stop(`${options.serial} is not the emulator. A system-signed build does not install on a retail phone; ` +
    'use devecocli run there. Pass --force-device to try anyway.');
}
console.log(`${options.serial}, bundle ${bundle}`);

// 2. Signer and SDK material.
step('Signer');
if (!options.challengeRepo) stop('pass --challenge-repo <dir> or set HACKATUM_CHALLENGE_REPO (the hackatum2026-challenge clone).', 2);
const signer = resolve(options.challengeRepo, SIGNER);
if (!existsSync(signer)) stop(`signing helper not found at ${signer}`, 2);
const products = readJson5(join(projectRoot, 'build-profile.json5')).app?.products ?? [];
const product = products.find((p) => p.name === 'default') ?? products[0];
const api = apiLevel(product?.compileSdkVersion ?? product?.targetSdkVersion ?? product?.compatibleSdkVersion);
if (api === undefined) stop('build-profile.json5 names no API level for the default product', 2);
console.log(`${signer}\nAPI ${api}, SDK ${sdk}`);

// 3. Build. A successful build may leave the HAP untouched when nothing changed. A failed one
// counts when it still wrote a new unsigned HAP: the ordinary signing step fails on a machine
// without signing configs, and the unsigned HAP is what gets signed.
if (options.build) {
  step('Build');
  const started = Date.now();
  const hvigor = join(home, 'tools', 'hvigor', 'bin', 'hvigorw.js');
  const node = join(home, 'tools', 'node', process.platform === 'win32' ? 'node.exe' : join('bin', 'node'));
  const build = run(node, [hvigor, 'assembleHap', '--mode', 'module', '-p', 'module=entry@default',
    '-p', 'product=default', '-p', 'buildMode=debug', '--no-daemon'], env);
  const present = existsSync(UNSIGNED_HAP);
  const fresh = present && statSync(UNSIGNED_HAP).mtimeMs >= started - 1000;
  if (build.status === 0) {
    if (!present) stop('the build passed but wrote no unsigned HAP.');
  } else if (fresh) {
    console.log('The build reported an error after the unsigned HAP was written (usually the ordinary signing); continuing.');
  } else {
    stop('the build failed before writing the unsigned HAP; see the output above.');
  }
} else if (!existsSync(UNSIGNED_HAP)) {
  stop(`--skip-build, but there is no ${UNSIGNED_HAP}`);
}
console.log(UNSIGNED_HAP);

// 4. Sign. The helper reads the API from the folder name and the build profile, so it gets a
// scratch project: the app's AppScope, a minimal profile, and the SDK linked as "<api>".
step(`Sign (${options.apl})`);
const scratch = mkdtempSync(join(tmpdir(), 'sleepingphone-sign-'));
mkdirSync(join(scratch, 'AppScope'));
copyFileSync(join(projectRoot, 'AppScope', 'app.json5'), join(scratch, 'AppScope', 'app.json5'));
writeFileSync(join(scratch, 'build-profile.json5'), JSON.stringify({
  app: { products: [{ name: 'default', compileSdkVersion: api, compatibleSdkVersion: api, runtimeOS: 'OpenHarmony' }] },
}, null, 2));
symlinkSync(sdk, join(scratch, String(api)), 'dir');
const signedHap = join(scratch, 'out', 'entry-default-system-signed.hap');
const sign = run(process.execPath, [signer, '--project-dir', scratch, '--sdk-dir', join(scratch, String(api)),
  '--hap', UNSIGNED_HAP, '--apl', options.apl, '--work-dir', join(scratch, 'out'), '--output', signedHap,
  '--java', join(javaHome, 'bin', `java${exe}`), '--keytool', join(javaHome, 'bin', `keytool${exe}`), '--force'], env);
if (sign.status !== 0 || !existsSync(signedHap)) stop('signing failed; see the output above.');
console.log(signedHap);

// 5. Install. A sign mismatch means an ordinary build is installed; removing it wipes the
// app data, so that is left to the person running the script.
step('Install');
const install = run(hdc, ['-t', options.serial, 'install', '-r', signedHap], env, true);
const outcome = installOutcome(install.output);
if (!outcome.ok) stop(outcome.message.replace('<serial>', options.serial).replace('<bundle>', bundle), 3);
console.log(outcome.message);

const dump = dumpFacts(run(hdc, ['-t', options.serial, 'shell', 'bm', 'dump', '-n', bundle], env, true).output,
  REQUIRED_PERMISSIONS);
console.log(`isSystemApp: ${dump.systemApp}`);
console.log(dump.missing.length === 0 ? `requested: ${REQUIRED_PERMISSIONS.join(', ')}` :
  `not requested: ${dump.missing.join(', ')}`);
const problem = installProblem(dump);
if (problem.length > 0) stop(problem, 4);

// 6. Launch.
if (options.launch) {
  step('Launch');
  const start = run(hdc, ['-t', options.serial, 'shell', 'aa', 'start', '-a', ABILITY, '-b', bundle], env);
  if (!/successfully/i.test(start.output)) stop('the app did not start; see the output above.', 5);
}
console.log('\nDone.');

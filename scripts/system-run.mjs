#!/usr/bin/env node
// Builds the app, signs it as a system app and installs and launches it on the DevEco emulator.
// The recipe and the reasons behind each step are in docs/build-system-app.md.
//
// Usage: node scripts/system-run.mjs [--serial 127.0.0.1:5555] [--challenge-repo <dir>]
//          [--apl system_basic|system_core] [--skip-build] [--force-device]
// Env: HDC_SERIAL, CHALLENGE_REPO, DEVECO_HOME (on macOS the Contents folder).

import { spawnSync } from 'node:child_process';
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readFileSync, statSync, symlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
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
import { fillFromDevEco } from './unit-test-env.mjs';

const PERMISSION = 'ohos.permission.READ_IMAGEVIDEO';
const ABILITY = 'EntryAbility';
const projectRoot = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const outputsDir = join(projectRoot, 'entry', 'build', 'default', 'outputs', 'default');
const unsignedHap = join(outputsDir, 'entry-default-unsigned.hap');
const systemHap = join(outputsDir, 'entry-default-system-signed.hap');

const USAGE = `Usage: node scripts/system-run.mjs [options]
  --serial <serial>        emulator serial (env HDC_SERIAL, default 127.0.0.1:5555)
  --challenge-repo <dir>   hackatum2026-challenge checkout (env CHALLENGE_REPO,
                           default ../hackatum2026-challenge)
  --apl <level>            system_basic (default) or system_core
  --skip-build             sign and install the HAP from the last system build
  --force-device           allow a serial that is not the emulator`;

function step(name) {
  console.log(`\n== ${name}`);
}

function stop(message) {
  console.error(`system-run: ${message}`);
  process.exit(1);
}

function devEcoHome() {
  const candidates = [process.env.DEVECO_HOME, process.platform === 'darwin' ? '/Applications/DevEco-Studio.app/Contents' : undefined];
  const home = candidates.find((dir) => dir && existsSync(join(dir, 'sdk', 'default', 'openharmony')));
  if (!home) {
    stop('DevEco Studio not found. Set DEVECO_HOME to the installation (on macOS the Contents folder).');
  }
  return home;
}

function run(command, args, options = {}) {
  const result = spawnSync(command, args, { encoding: 'utf8', maxBuffer: 50 * 1024 * 1024, ...options });
  if (result.error) {
    stop(`${command} could not start: ${result.error.message}`);
  }
  return result;
}

const options = parseArgs(process.argv.slice(2), process.env);
if (options.help) {
  console.log(USAGE);
  process.exit(0);
}
if (options.error) {
  stop(`${options.error}\n\n${USAGE}`);
}
if (!isEmulatorSerial(options.serial) && !options.forceDevice) {
  stop(`${options.serial} is not the emulator. A system-signed HAP does not install on a retail phone; ` +
    'pass --force-device only if you know the device accepts it.');
}

const home = devEcoHome();
const sdkDir = join(home, 'sdk', 'default', 'openharmony');
const hdc = join(sdkDir, 'toolchains', process.platform === 'win32' ? 'hdc.exe' : 'hdc');
const javaBin = process.platform === 'darwin' ? join(home, 'jbr', 'Contents', 'Home', 'bin') : join(home, 'jbr', 'bin');
const challengeRepo = resolve(options.challengeRepo ?? join(projectRoot, '..', 'hackatum2026-challenge'));
const signer = join(challengeRepo, 'skills', 'ohos-system-app-dev', 'scripts', 'system-app-sign.mjs');
if (!existsSync(signer)) {
  stop(`Signing helper not found: ${signer}\nPass --challenge-repo or set CHALLENGE_REPO.`);
}
const appJsonText = readFileSync(join(projectRoot, 'AppScope', 'app.json5'), 'utf8');
const bundle = appJsonText.match(/"bundleName"\s*:\s*"([^"]+)"/)?.[1];
const api = apiLevel(readFileSync(join(projectRoot, 'build-profile.json5'), 'utf8')
  .match(/"compatibleSdkVersion"\s*:\s*"?([^",\n]+)"?/)?.[1]);
if (!bundle || api === undefined) {
  stop('Could not read the bundle name from AppScope/app.json5 or the API level from build-profile.json5.');
}

step(`Emulator ${options.serial}`);
const targets = listedTargets(run(hdc, ['list', 'targets']).stdout);
if (!targets.includes(options.serial)) {
  stop(`${options.serial} is not connected. Connected: ${targets.join(', ') || 'none'}. ` +
    'Start it with `devecocli emulator start "<name>"`.');
}
console.log('connected');

if (options.skipBuild) {
  step('Build skipped');
} else {
  step('Build (hvigorw assembleHap -p systemApp=true)');
  // devecocli build cannot pass -p, and the system-only permissions are added by
  // entry/hvigorfile.ts only when systemApp=true. --no-daemon keeps a daemon started for the
  // ordinary build from being reused.
  const startedAt = Date.now();
  const build = run(process.platform === 'win32' ? 'hvigorw.bat' : 'hvigorw', ['assembleHap',
    '-p', 'product=default', '-p', 'buildMode=debug', '-p', 'systemApp=true', '--no-daemon'],
  { cwd: projectRoot, stdio: 'inherit', env: fillFromDevEco(process.env, home, process.platform) });
  const fresh = existsSync(unsignedHap) && statSync(unsignedHap).mtimeMs >= startedAt - 1000;
  if (!fresh) {
    stop(`The build did not produce ${unsignedHap} (exit code ${build.status}).`);
  }
  if (build.status !== 0) {
    // Without local signing material the ordinary SignHap step fails; the unsigned HAP is what we sign.
    console.log(`hvigorw exited with ${build.status}, but the unsigned HAP is fresh; continuing.`);
  }
  const packaged = readFileSync(join(projectRoot, 'entry', 'build', 'default', 'intermediates', 'package', 'default',
    'module.json'), 'utf8');
  if (!packaged.includes(`"${PERMISSION}"`)) {
    stop(`The built module.json does not request ${PERMISSION}; check entry/hvigorfile.ts.`);
  }
}
if (!existsSync(unsignedHap)) {
  stop(`No unsigned HAP at ${unsignedHap}. Run without --skip-build.`);
}
console.log(unsignedHap);

step(`System-sign (--apl ${options.apl})`);
// The signer reads AppScope/app.json5 and a build profile from --project-dir, and wants the SDK
// folder named by the API number. A temp folder holds both, so the repo and the SDK stay untouched.
const scratch = mkdtempSync(join(tmpdir(), 'sleeping-phone-sign-'));
mkdirSync(join(scratch, 'AppScope'));
copyFileSync(join(projectRoot, 'AppScope', 'app.json5'), join(scratch, 'AppScope', 'app.json5'));
writeFileSync(join(scratch, 'build-profile.json5'), scratchBuildProfile(api));
symlinkSync(sdkDir, join(scratch, String(api)), 'dir');
const sign = run(process.execPath, [signer,
  '--project-dir', scratch,
  '--sdk-dir', join(scratch, String(api)),
  '--hap', unsignedHap,
  '--apl', options.apl,
  '--work-dir', join(scratch, 'out'),
  '--java', join(javaBin, 'java'),
  '--keytool', join(javaBin, 'keytool'),
  '--force',
], { stdio: ['ignore', 'pipe', 'inherit'] });
if (sign.status !== 0) {
  stop(`Signing failed (exit code ${sign.status}). The signer's messages are above.`);
}
let signed;
try {
  signed = JSON.parse(sign.stdout);
} catch (e) {
  stop(`Could not read the signer's result:\n${sign.stdout}`);
}
copyFileSync(signed.signedHap, systemHap);
console.log(`${systemHap} (${signed.appFeature}, apl ${signed.apl}, sha256 ${signed.sha256})`);

step(`Install ${bundle}`);
const install = run(hdc, ['-t', options.serial, 'install', '-r', systemHap]);
const installed = readInstallOutput(`${install.stdout}${install.stderr}`);
if (!installed.ok) {
  stop(installed.message);
}
console.log('installed');

step('Check the installed bundle');
const dump = readBundleDump(run(hdc, ['-t', options.serial, 'shell', 'bm', 'dump', '-n', bundle]).stdout, PERMISSION);
console.log(`isSystemApp: ${dump.systemApp}`);
console.log(`${PERMISSION} requested: ${dump.permissionRequested}`);
if (!dump.systemApp) {
  stop('The bundle is not installed as a system app.');
}

step(`Launch ${ABILITY}`);
const launch = run(hdc, ['-t', options.serial, 'shell', 'aa', 'start', '-b', bundle, '-a', ABILITY]);
const launched = readLaunchOutput(`${launch.stdout}${launch.stderr}`);
if (!launched.ok) {
  stop(launched.message);
}
console.log('launched');

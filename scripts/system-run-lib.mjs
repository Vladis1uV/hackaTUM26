// Decisions of the system-run script that need no device, SDK or build.
// Kept apart from the script so they can be checked anywhere: node --test scripts/

export const DEFAULT_SERIAL = '127.0.0.1:5555';
export const DEFAULT_APL = 'system_basic';
export const ALLOWED_APLS = ['system_basic', 'system_core'];

/**
 * Reads the command line. Values fall back to the environment, then to defaults.
 *
 * @param {string[]} argv the arguments after the script name
 * @param {Record<string, string | undefined>} env
 * @returns {{ serial: string, challengeRepo?: string, apl: string, forceDevice: boolean,
 *   skipBuild: boolean, help: boolean, error?: string }}
 */
export function parseArgs(argv, env) {
  const options = {
    serial: env.HDC_SERIAL || DEFAULT_SERIAL,
    challengeRepo: env.CHALLENGE_REPO || undefined,
    apl: DEFAULT_APL,
    forceDevice: false,
    skipBuild: false,
    help: false,
  };
  const valueFlags = { '--serial': 'serial', '--challenge-repo': 'challengeRepo', '--apl': 'apl' };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--force-device') {
      options.forceDevice = true;
    } else if (arg === '--skip-build') {
      options.skipBuild = true;
    } else if (arg === '--help' || arg === '-h') {
      options.help = true;
    } else if (arg in valueFlags) {
      const value = argv[i + 1];
      if (value === undefined || value.startsWith('--')) {
        return { ...options, error: `${arg} needs a value.` };
      }
      options[valueFlags[arg]] = value;
      i++;
    } else {
      return { ...options, error: `Unknown argument: ${arg}` };
    }
  }
  if (!ALLOWED_APLS.includes(options.apl)) {
    return { ...options, error: `--apl must be one of: ${ALLOWED_APLS.join(', ')}` };
  }
  return options;
}

/**
 * The DevEco emulator is reached over a local TCP port (127.0.0.1:<port>). A phone over USB
 * has a hardware serial, and a phone over Wi-Fi a LAN address, so neither matches.
 */
export function isEmulatorSerial(serial) {
  return /^(127\.0\.0\.1|localhost):\d+$/.test(serial);
}

/**
 * The API level of an SDK version as written in build-profile.json5: "6.0.0(20)" or 20.
 * The signer names the SDK folder by this number, so "6" from "6.0.0" would be wrong.
 */
export function apiLevel(version) {
  if (typeof version === 'number' && Number.isInteger(version)) {
    return version;
  }
  const text = String(version ?? '');
  const inParens = text.match(/\((\d+)\)/);
  if (inParens) {
    return Number.parseInt(inParens[1], 10);
  }
  return /^\d+$/.test(text) ? Number.parseInt(text, 10) : undefined;
}

/**
 * The minimal build profile the signer reads: it takes only products[0]'s SDK versions.
 * The project's own file is not used, because it may hold local signingConfigs and
 * writes the versions as "6.0.0(20)", which the signer would read as 6.
 */
export function scratchBuildProfile(api) {
  return JSON.stringify({
    app: { products: [{ name: 'default', compileSdkVersion: api, compatibleSdkVersion: api, runtimeOS: 'OpenHarmony' }] },
  }, null, 2) + '\n';
}

/** Reads `hdc install` output. hdc exits with 0 even when the install fails. */
export function readInstallOutput(output) {
  if (/install bundle successfully/i.test(output)) {
    return { ok: true };
  }
  if (output.includes('9568332')) {
    return {
      ok: false,
      message: 'Install refused (9568332, sign info inconsistent): an ordinary-signed build of this bundle is ' +
        'installed on the emulator. Remove it first with `hdc -t <serial> uninstall <bundle>`. This wipes the ' +
        'app data, so this script does not do it for you.',
    };
  }
  return { ok: false, message: `Install failed:\n${output.trim()}` };
}

/** Reads `aa start` output. */
export function readLaunchOutput(output) {
  return /start ability successfully/i.test(output)
    ? { ok: true }
    : { ok: false, message: `Launch failed:\n${output.trim()}` };
}

/** Reads `bm dump -n <bundle>`: is it a system app, and is the permission requested. */
export function readBundleDump(output, permission) {
  return {
    systemApp: /"isSystemApp"\s*:\s*true/.test(output),
    permissionRequested: output.includes(`"${permission}"`),
  };
}

/** `hdc list targets` prints one serial per line, or "[Empty]". */
export function listedTargets(output) {
  return output.split(/\r?\n/).map((line) => line.trim()).filter((line) => line.length > 0 && line !== '[Empty]');
}

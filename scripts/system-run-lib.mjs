// Plain decisions for system-run.mjs, kept apart so they can be checked without DevEco
// Studio or a device: node --test scripts/

/**
 * The API level from a build-profile SDK version such as "6.0.0(20)" or 20. The number in
 * brackets wins, because the leading "6" of "6.0.0(20)" is the HarmonyOS release, not the API.
 *
 * @param {string | number | undefined} value
 * @returns {number | undefined}
 */
export function apiLevel(value) {
  if (typeof value === 'number' && Number.isInteger(value)) {
    return value;
  }
  const text = String(value ?? '');
  const bracketed = text.match(/\((\d+)\)/);
  if (bracketed) {
    return Number.parseInt(bracketed[1], 10);
  }
  const plain = text.match(/^\s*(\d+)\s*$/);
  return plain ? Number.parseInt(plain[1], 10) : undefined;
}

/**
 * True for a serial that names the DevEco emulator. The emulator is reached over a local
 * TCP port ("127.0.0.1:5555"); a phone has a hardware serial.
 *
 * @param {string} serial
 */
export function isEmulatorSerial(serial) {
  return /^(127\.0\.0\.1|localhost):\d+$/.test(serial.trim());
}

/**
 * The emulators among the lines of `hdc list targets`.
 *
 * @param {string} output
 * @returns {string[]}
 */
export function emulatorTargets(output) {
  return output.split(/\r?\n/).map((line) => line.trim()).filter((line) => isEmulatorSerial(line));
}

/**
 * Reads the output of `hdc install`.
 *
 * @param {string} output
 * @returns {{ ok: boolean, code?: string, message: string }}
 */
export function installOutcome(output) {
  if (/install bundle successfully/i.test(output)) {
    return { ok: true, message: 'installed' };
  }
  const code = output.match(/code:\s*(\d+)/i)?.[1] ?? output.match(/\b(95\d{5})\b/)?.[1];
  if (code === '9568332') {
    return {
      ok: false,
      code,
      message: 'An ordinary-signed build of this bundle is installed (9568332 install sign info inconsistent). ' +
        'Remove it first with `hdc -t <serial> uninstall <bundle>`. This wipes the app data on the emulator, ' +
        'so the script does not do it for you.',
    };
  }
  return { ok: false, code, message: output.trim() || 'hdc install printed nothing' };
}

/**
 * What `bm dump -n <bundle>` says about the install.
 *
 * @param {string} output
 * @param {string[]} permissions the permissions that must be requested
 * @returns {{ systemApp: boolean, missing: string[] }}
 */
export function dumpFacts(output, permissions) {
  return {
    systemApp: /"isSystemApp"\s*:\s*true/.test(output),
    missing: permissions.filter((name) => !output.includes(`"${name}"`)),
  };
}

/**
 * Why the install is not usable, or '' when it is: it must be a system app and request every
 * required permission. A HAP built without SLEEPINGPHONE_SYSTEM_BUILD (for example an ordinary
 * build signed with --skip-build) installs as a system app but lacks the gallery permission.
 *
 * @param {{ systemApp: boolean, missing: string[] }} facts from dumpFacts
 */
export function installProblem(facts) {
  if (!facts.systemApp) {
    return 'the install is not a system app.';
  }
  if (facts.missing.length > 0) {
    return `the install does not request ${facts.missing.join(', ')}. The HAP was probably built without ` +
      'SLEEPINGPHONE_SYSTEM_BUILD=1 (an ordinary build with --skip-build); run the script without --skip-build.';
  }
  return '';
}

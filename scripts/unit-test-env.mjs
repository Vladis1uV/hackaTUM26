// Works out the environment `hvigorw test` needs from a DevEco Studio installation.
// Kept apart from the runner so it can be checked without DevEco Studio:
// node --test scripts/

import path from 'node:path';

/**
 * Fills what is missing in `env` from the DevEco Studio installation at `home`, and returns
 * a new object. Anything the caller already set is kept: DEVECO_SDK_HOME and JAVA_HOME are
 * only set when absent, and the bundled tool folders go to the END of PATH, so tools the
 * caller put on PATH still win.
 *
 * @param {Record<string, string | undefined>} env the caller's environment
 * @param {string} home the installation (on macOS the `Contents` folder)
 * @param {string} platform a `process.platform` value
 */
export function fillFromDevEco(env, home, platform) {
  const p = platform === 'win32' ? path.win32 : path.posix;
  const filled = { ...env };
  const javaHome = platform === 'darwin' ? p.join(home, 'jbr', 'Contents', 'Home') : p.join(home, 'jbr');
  const nodeBin = platform === 'win32' ? p.join(home, 'tools', 'node') : p.join(home, 'tools', 'node', 'bin');
  const toolDirs = [p.join(home, 'tools', 'hvigor', 'bin'), p.join(home, 'tools', 'ohpm', 'bin'), nodeBin,
    p.join(javaHome, 'bin')];

  const pathKey = Object.keys(filled).find((key) => key.toUpperCase() === 'PATH') ?? 'PATH';
  const current = (filled[pathKey] ?? '').split(p.delimiter).filter((entry) => entry.length > 0);
  for (const dir of toolDirs) {
    if (!current.includes(dir)) {
      current.push(dir);
    }
  }
  filled[pathKey] = current.join(p.delimiter);

  if (!filled.DEVECO_SDK_HOME) {
    filled.DEVECO_SDK_HOME = p.join(home, 'sdk');
  }
  if (!filled.JAVA_HOME) {
    filled.JAVA_HOME = javaHome;
  }
  return filled;
}

/**
 * Decides which installation, if any, the environment is filled from.
 *
 * An explicit DEVECO_HOME is always used, whether or not hvigorw is already on PATH: a
 * shell with only hvigorw on PATH still lacks the SDK and Java settings. Without it, the
 * default installation is used when there is one, for the same reason. Filling never
 * replaces what the caller set, so this is safe for a shell that is already complete.
 * Only a shell that finds hvigorw on a machine with no known installation is left as it is.
 *
 * @returns {{ home?: string, error?: string }}
 */
export function chooseDevEcoHome({ explicitHome, explicitHomeValid, hvigorOnPath, defaultHome }) {
  if (explicitHome) {
    if (explicitHomeValid) {
      return { home: explicitHome };
    }
    return { error: `DEVECO_HOME is set to ${explicitHome}, but there is no tools/hvigor/bin folder in it.` };
  }
  if (defaultHome) {
    return { home: defaultHome };
  }
  if (hvigorOnPath) {
    return {};
  }
  return { error: 'hvigorw is not on PATH and DevEco Studio was not found in its default location.' };
}

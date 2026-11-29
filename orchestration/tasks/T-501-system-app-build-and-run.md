# T-501 System-app build, sign and run on the emulator

- Track: conductor
- Owner: @Arsen1y24
- Status: to do
- Depends on: none. This is the prerequisite for every task that reads the gallery or the call
  log, so it goes first.

## Goal
Anyone on the team can build the app, sign it as a system app with one command, and install
and launch it on the emulator. The gallery permission is declared. The ordinary build for
the phone still works unchanged.

## Paths
`entry/src/main/module.json5` (add the permission), `build-profile.json5` only if a product
is added (never commit `signingConfigs`), `scripts/` (a new wrapper), `docs/build-system-app.md`
(extend the hand-written recipe that is already there).

## Acceptance
- [ ] `entry/src/main/module.json5` declares `ohos.permission.READ_IMAGEVIDEO` with a reason string. (Call-log permissions are not added here; they are a later task if the team wants them.)
- [ ] `scripts/system-run.mjs` (run with `node -I` or plain node): builds the app, finds the exact unsigned HAP, system-signs it with `skills/ohos-system-app-dev/scripts/system-app-sign.mjs` from the challenge repo at `--apl system_basic`, then installs and launches it on the emulator. It takes the emulator serial and the challenge-repo path as arguments or env, reads the key material only from the SDK, and prints each step's result. It never touches the phone: it refuses a serial that is not the emulator unless `--force-device` is given.
- [ ] The script is idempotent: on `9568332 install sign info inconsistent` it stops and says an ordinary-signed build is installed and must be removed first (which wipes app data), and does not uninstall on its own.
- [ ] After `node scripts/system-run.mjs`, `hdc shell bm dump -n <bundle>` shows `isSystemApp: true` and `READ_IMAGEVIDEO` requested, and the app launches.
- [ ] The ordinary build still works: `devecocli build` and `devecocli run` install and launch the app on the phone (checked by @Vladis1uV on the pull request) with no system permission.
- [ ] `docs/build-system-app.md` is updated so the recipe matches the script, and `README.md`'s build section points to it.
- [ ] Checked on: the emulator (system build) and the phone (ordinary build, by @Vladis1uV).

## Out of scope
The gallery watcher (T-210), the recognition stub (T-110), the call log, two separate
bundle ids (keep one bundle; the difference is only the signing).

## Pointers
`docs/build-system-app.md` and `orchestration/PLATFORM_FACTS.md`, section "Verified on the
emulator as a system app"; the signing helper's `--help`. The verified manual steps used a
scratch folder with a numeric-named SDK symlink; the script should set that up itself in a
temp dir.

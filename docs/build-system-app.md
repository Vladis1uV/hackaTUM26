# Building and running the system-signed app on the emulator

The app reads the gallery and the call log as a **system app**. A system app runs only on the
**DevEco emulator**, not on the retail Pura 70. The normal DevEco signing makes an ordinary app,
which cannot read those sources. So the run loop for the emulator, the only target since CP-05,
is different from `devecocli run`.

There is one codebase and one bundle, built two ways:

| Build | Target | How | Restricted permissions |
| --- | --- | --- | --- |
| ordinary | any device; not used since CP-05 | `devecocli build`, `devecocli run` | none; the app installs but has no input |
| system | the emulator | `node scripts/system-run.mjs` | `READ_IMAGEVIDEO`, `READ_CALL_LOG`, `WRITE_CALL_LOG`, `GRANT_SENSITIVE_PERMISSIONS`, added at build time |

The recipe uses only the public development material in the Full SDK; no Huawei account and
no secrets in the repo. It was verified on 2026-11-29 (see `orchestration/PLATFORM_FACTS.md`).

## One command

```
node scripts/system-run.mjs --challenge-repo <path to the hackatum2026-challenge clone>
```

What you need:
- DevEco Studio in its default location, or `DEVECO_HOME` pointing at it (on macOS, the
  `Contents` folder).
- A started emulator (`devecocli emulator start`; we use "Pura 90"). With exactly one
  emulator connected it is found by itself; otherwise pass `--serial 127.0.0.1:5555`.
- A clone of the challenge repository, for its signing helper
  `skills/ohos-system-app-dev/scripts/system-app-sign.mjs`. `HACKATUM_CHALLENGE_REPO` can be
  set instead of `--challenge-repo`.

The script prints each step:
1. **Target:** it refuses any serial that is not the emulator (a local port such as
   `127.0.0.1:5555`), because a system-signed build does not install on a retail phone.
   `--force-device` overrides this.
2. **Build:** the hvigor build with `SLEEPINGPHONE_SYSTEM_BUILD=1`, which makes
   `entry/hvigorfile.ts` add the restricted permissions to the module. A failing ordinary signing
   step is fine as long as a new unsigned HAP was written. `--skip-build` signs the HAP that
   is already there; if that HAP came from an ordinary build, the install lacks the gallery
   permission and the script stops with exit 4.
3. **Sign:** it makes a scratch project in the system temp folder (the app's
   `AppScope/app.json5`, a minimal `build-profile.json5`, and the SDK linked under the API
   number, which is how the helper finds it). Then it calls the helper at `system_core` (the
   default), which the app needs to grant itself the call-log permissions; `--apl system_basic`
   is allowed but then the call log cannot be read.
4. **Install:** `hdc install -r`, then `bm dump` must show `isSystemApp: true` and
   `READ_IMAGEVIDEO` requested; otherwise the script stops with exit 4.
5. **Launch:** `aa start`. `--no-launch` skips it.

Running it again reinstalls over the system build and keeps the app data.

### `9568332 install sign info inconsistent`

An ordinary-signed build of the same bundle is installed on the emulator (for example from
`devecocli run`). The script stops and says so. Remove it with
`hdc -t 127.0.0.1:5555 uninstall com.hackatum26.sleepingphone` and run the script again.
Uninstalling wipes the app's data on the emulator, which is why the script does not do it.
The same happens the other way: `devecocli run` on an emulator with the system build fails
until the system build is uninstalled.

## Why the permissions are not in `module.json5`

`READ_IMAGEVIDEO` and the call-log permissions are restricted. A retail phone refuses to install an ordinary
app that requests it (`9568289 install failed due to grant request permissions failed`;
seen on the Pura 70). So `module.json5` stays the ordinary build, and `entry/hvigorfile.ts`
adds them only for the system build, through the hvigor module context
(`getModuleJsonOpt` / `setModuleJsonOpt`). The reason strings are `gallery_reason` and
`call_log_reason`.

## The same steps by hand

If the script cannot be used, these are the steps it runs:

1. `SLEEPINGPHONE_SYSTEM_BUILD=1 devecocli build`. The **unsigned** HAP is at
   `entry/build/default/outputs/default/entry-default-unsigned.hap`.
2. A scratch folder outside the repo with `AppScope/app.json5` copied from the project, a
   `build-profile.json5` with `{ "app": { "products": [ { "name": "default",
   "compileSdkVersion": 20, "compatibleSdkVersion": 20, "runtimeOS": "OpenHarmony" } ] } }`,
   and a symlink named `20` to `.../DevEco-Studio.app/Contents/sdk/default/openharmony`.
   (The project's own profile says `6.0.0(20)`, and the helper would read the `6`.)
3. Sign:
   ```
   node <challenge-repo>/skills/ohos-system-app-dev/scripts/system-app-sign.mjs \
     --project-dir <scratch> --sdk-dir <scratch>/20 \
     --hap <unsigned.hap> --apl system_core \
     --java <jbr>/bin/java --keytool <jbr>/bin/keytool --force
   ```
4. Install and launch on the emulator:
   ```
   hdc -t 127.0.0.1:5555 install -r <signed.hap>
   hdc -t 127.0.0.1:5555 shell aa start -b com.hackatum26.sleepingphone -a EntryAbility
   ```

## Why not the phone

The retail image trusts only Huawei's certificate chain, so a dev-signed system app will
not install on the Pura 70. The jury expects the submission to also launch on a real
device. The ordinary build still installs there, but it has no input: the photo picker was
removed at CP-05. This is open with the organisers (CP-05, Risk 1).

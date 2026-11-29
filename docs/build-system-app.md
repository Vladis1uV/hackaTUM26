# Building and running the system-signed app on the emulator

The app reads the gallery (and, if we use them, the call log and messages) as a **system
app**. A system app runs only on the **DevEco emulator**, not on the retail Pura 70. The
normal DevEco signing makes an ordinary app, which cannot read those sources. So the run
loop for the emulator target is different from `devecocli run`.

This is the recipe verified on 2026-11-29 (see `orchestration/PLATFORM_FACTS.md`). It uses
only the public development material in the Full SDK; no Huawei account, no secrets in the
repo.

## One-time setup

1. An emulator from `devecocli emulator list` (we use "Pura 90"), started and shown as
   `Connected` by `hdc list targets`.
2. A scratch folder for the signer, outside the repo, holding:
   - `AppScope/app.json5` copied from the project (for the bundle name);
   - a small `build-profile.json5` with `{ "app": { "products": [ { "name": "default",
     "compileSdkVersion": 20, "compatibleSdkVersion": 20, "runtimeOS": "OpenHarmony" } ] } }`;
   - a symlink named `20` pointing at the SDK's `openharmony` folder
     (`.../DevEco-Studio.app/Contents/sdk/default/openharmony`), because the signer expects
     the SDK dir to be named by the API number.

## Each build

1. `devecocli build` — produces the **unsigned** HAP at
   `entry/build/default/outputs/default/entry-default-unsigned.hap`. (The ordinary SignHap
   step may fail; the unsigned HAP is what we sign.)
2. System-sign it with the helper from the challenge skills:
   ```
   node <challenge-repo>/skills/ohos-system-app-dev/scripts/system-app-sign.mjs \
     --project-dir <scratch> --sdk-dir <scratch>/20 \
     --hap <unsigned.hap> --apl system_basic \
     --java <jbr>/bin/java --keytool <jbr>/bin/keytool --force
   ```
   Use `--apl system_core` only if the app must self-grant a permission the dialog refuses
   (the call log). For the gallery, `system_basic` is enough.
3. Install and launch on the emulator (never the phone):
   ```
   hdc -t 127.0.0.1:5555 install -r <signed.hap>
   hdc -t 127.0.0.1:5555 shell aa start -b <bundle> -a EntryAbility
   ```
   On `9568332 install sign info inconsistent`, an ordinary-signed build of the same bundle
   is already installed; uninstall it first (this wipes app data — agree before doing it).

## To make the submission reproducible

A script (task T-501) will wrap build → sign → install → launch so the team does not run
these by hand. Until it exists, use the steps above.

## Why not the phone

The retail image trusts only Huawei's certificate chain, so a dev-signed system app will
not install on the Pura 70. The jury expects the submission to also launch on a real
device: the ordinary (non-privileged) build still installs and launches on the Pura 70, it
just has no access to the restricted sources there.

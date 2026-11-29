# Building and running the system-signed app on the emulator

The app reads the gallery (and, if we use them, the call log and messages) as a **system
app**. A system app runs only on the **DevEco emulator**, not on the retail Pura 70. The
normal DevEco signing makes an ordinary app, which cannot read those sources. So the run
loop for the emulator target is different from `devecocli run`.

The recipe below was verified on 2026-11-29 (see `orchestration/PLATFORM_FACTS.md`). It uses
only the public development material in the Full SDK; no Huawei account, no secrets in the
repo.

## Two builds, one codebase

| | Ordinary build | System build |
| --- | --- | --- |
| For | the Pura 70 (and the emulator) | the emulator only |
| Command | `devecocli build`, `devecocli run` | `node scripts/system-run.mjs` |
| Signing | your local DevEco signing (`signingConfigs`, never committed) | the Full SDK development identity, `hos_system_app` |
| `READ_IMAGEVIDEO` | not requested | requested |

`module.json5` does **not** declare `READ_IMAGEVIDEO`. It is a `system_basic` permission:
when an ordinary-signed build declares it, the install fails with `9568289 grant request
permissions failed. PermissionName: ohos.permission.READ_IMAGEVIDEO` (seen on the emulator).
So `entry/hvigorfile.ts` adds it, together with its reason string `gallery_reason`, only
when hvigor gets `-p systemApp=true`. The script passes that; `devecocli build` does not.

## Run

Once per machine: the challenge repo checked out next to this one
(`../hackatum2026-challenge`), for the signing helper.

```bash
devecocli emulator start "<name from devecocli emulator list>"   # we use "Pura 9" or "Pura 90"
node scripts/system-run.mjs
```

It prints one block per step and stops at the first failure:

1. **Emulator:** checks that the serial is listed by `hdc list targets`.
2. **Build:** `hvigorw assembleHap -p product=default -p buildMode=debug -p systemApp=true --no-daemon`,
   then checks that the unsigned HAP is fresh and that the built `module.json` requests
   `READ_IMAGEVIDEO`. A failing ordinary `SignHap` step (no local signing material) is
   reported and ignored: the unsigned HAP is what gets signed.
3. **System-sign:** runs the challenge repo's
   `skills/ohos-system-app-dev/scripts/system-app-sign.mjs` at `--apl system_basic`. The
   signer wants a project folder with `AppScope/app.json5` and a `build-profile.json5`, and
   the SDK folder named by the API number. The script builds both in a new temp folder
   (`sleeping-phone-sign-*`, with a symlink `20` to the SDK's `openharmony` folder), so
   neither the repo nor the SDK is changed. The result is copied to
   `entry/build/default/outputs/default/entry-default-system-signed.hap`.
4. **Install:** `hdc -t <serial> install -r`.
5. **Check:** `hdc shell bm dump -n com.hackatum26.sleepingphone` must show
   `isSystemApp: true`; it also prints whether `READ_IMAGEVIDEO` is requested.
6. **Launch:** `hdc shell aa start -b com.hackatum26.sleepingphone -a EntryAbility`.

Options (also `--help`):

| Option | Env | Default |
| --- | --- | --- |
| `--serial <serial>` | `HDC_SERIAL` | `127.0.0.1:5555` |
| `--challenge-repo <dir>` | `CHALLENGE_REPO` | `../hackatum2026-challenge` |
| `--apl system_basic\|system_core` | | `system_basic` |
| `--skip-build` | | sign and install the last system build |
| `--force-device` | | off: a serial that is not `127.0.0.1:<port>` is refused |

`DEVECO_HOME` points at DevEco Studio when it is not in `/Applications` (on macOS the
`Contents` folder). The key material is read only from the SDK.

Use `--apl system_core` only if the app must self-grant a permission the dialog refuses
(the call log). For the gallery, `system_basic` is enough.

## Switching between the builds on the emulator

The two builds have different signatures. Installing one over the other fails with
`9568332 install sign info inconsistent`; the script stops there and says so. Remove the
installed one first:

```bash
hdc -t 127.0.0.1:5555 uninstall com.hackatum26.sleepingphone
```

This wipes the app's data on the emulator, so the script never does it on its own. Agree
before doing it on a shared device. Re-running the script over a system build needs no
uninstall.

## Why not the phone

The retail image trusts only Huawei's certificate chain, so a dev-signed system app will
not install on the Pura 70. The jury expects the submission to also launch on a real
device: the ordinary (non-privileged) build still installs and launches on the Pura 70, it
just has no access to the restricted sources there. The script refuses a serial that is not
the emulator unless `--force-device` is given.

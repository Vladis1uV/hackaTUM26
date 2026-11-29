# T-601 Call log: the last 30 days, per-person stats, and the demo month

- Track: actions
- Owner: @Vladis1uV
- Status: blocked by T-600
- Depends on: T-600.

## Goal
The app reads the system call log on the emulator, turns it into `CallRecord`s and per-number
`CallerStats` for the last 30 days, and can write a demo month of calls into the log (and
remove exactly those again) from Demo setup.

## Paths
`entry/src/main/ets/model/Calls.ets`, `entry/src/main/ets/services/actions/CallLog*.ets` (an
untyped `.ts` file is allowed for the system APIs), `entry/src/main/ets/pages/DemoSetupPage.ets`
(two buttons), `entry/hvigorfile.ts` (system-build permissions), `scripts/system-run*.mjs`
(sign at `system_core`), tests under `entry/src/test/actions/`.

## Acceptance
- [ ] The system build requests `READ_CALL_LOG`, `WRITE_CALL_LOG` and `GRANT_SENSITIVE_PERMISSIONS` (added by `entry/hvigorfile.ts`, like `READ_IMAGEVIDEO`), and `system-run.mjs` signs at `system_core`. The script's check after install covers the new permissions.
- [ ] On first use the app self-grants the two call-log permissions (`grantUserGrantedPermission`, as in the probe). A failure gives a message fit to show, not a crash.
- [ ] `recent(context, days)` returns `CallRecord`s newest first: `answer_state` 0 → `missed`, 1 → `answered`, 2 → `rejected`; `call_direction` 0 → `in`, 1 → `out`. Other values are skipped and counted in the log.
- [ ] `stats(records)` (no Kit import, unit-tested) gives `CallerStats` per number: calls, answered, missed, rejected, last call. Numbers are compared after removing spaces and dashes.
- [ ] `seedDemo(context, now)` writes a month of calls that makes the demo work: Mom calls every few days and is nearly always answered; a colleague sometimes; one unknown number once. Today: a missed call from Mom and a rejected call from an unknown number. It does not double rows if run twice, and every row it writes can be told apart from a real one (a marker in a column such as `extra1`; say which).
- [ ] `removeDemo(context)` deletes exactly the rows with that marker.
- [ ] Demo setup has "Add demo calls" and "Remove demo calls", each reporting how many rows changed.
- [ ] Find which column the system Phone app uses for the date (it shows 1970/1/1 today, PLATFORM_FACTS) and fill it, if found within 30 minutes; otherwise say so in the report.
- [ ] `node scripts/unit-test.mjs` and `devecocli build` pass.
- [ ] Checked on: emulator: after "Add demo calls" the Phone app lists them with the right missed / rejected marks, and `recent` returns them; after "Remove demo calls" they are gone.

## Out of scope
Judging the calls (T-603). Messages. Placing calls.

## Pointers
`orchestration/PLATFORM_FACTS.md` (call log rows); the probe code that inserted and read rows is
summarised in PR #51; provider `datashare:///com.ohos.calllogability`, table
`datashare:///com.ohos.calllogability/calls/calllog`; `docs/build-system-app.md`.

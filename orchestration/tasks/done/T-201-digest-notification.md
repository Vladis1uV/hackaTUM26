# T-201 Notify when the digest is ready

- Track: actions
- Owner: @TalaMoana
- Status: done (merged; the device check on the Pura 70 is still open, see T-200)
- Depends on: T-300

## Goal
When a digest run finishes, the user gets one system notification that summarises it and
opens the app.

## Paths
`entry/src/main/ets/services/actions/`, `entry/src/test/actions/`.

## Acceptance
- [ ] A service takes a `DigestReport` and publishes one notification with the counts.
- [ ] No notification when nothing was processed.
- [ ] If the user has not allowed notifications, the service reports that instead of throwing.
- [ ] `devecocli build` passes.
- [ ] Checked on: build and tests by the owner.
- [ ] Device check on the pull request by @Vladis1uV: the notification appears and opens the app.

## Out of scope
Calling the service from the UI (that is a `ui` task), agent reminders, background scheduling.

## Pointers
`DigestReport` in `DigestService.ets`; `PLATFORM_FACTS.md`: notifications work, agent reminders do not.

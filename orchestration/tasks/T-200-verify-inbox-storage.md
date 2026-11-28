# T-200 Device checks left open by merged tasks

- Track: actions (device verification, done by the phone holder)
- Owner: @Vladis1uV
- Status: to do
- Depends on: none for the first five checks; T-204 for the set-aside check

## Goal
Everything that was merged on the strength of builds, tests or the emulator is checked on
the Pura 70, and each result is written where the task left the gap.

## Paths
`orchestration/reports/` (the reports named below), `entry/src/test/actions/`.

## Acceptance
- [ ] Inbox storage: a second `save()` replaces the first file's content (rename over an existing file works); result added to report T-001 and to the open review thread of PR #1.
- [ ] Inbox storage: a photo capture is still listed after closing and reopening the app (left open by T-001).
- [ ] Notification: the device-check table in report T-201 is run and filled in, including step 8.
- [ ] Demo history: it loads and is removed, and real captures stay (left open by T-202).
- [ ] Digest: with a working model, a run produces suggestions and accepting one creates the calendar event (left open by T-002; needs T-106 or a key for the current extractor).
- [ ] After T-204: a corrupt `captures.json` is set aside and the next save does not overwrite it.
- [ ] Each result is recorded as passed, failed or not run, with the commit that was tested.
- [ ] Checked on: device.

## Out of scope
Fixing what fails: a failed check becomes a new task.

## Pointers
Reports T-001, T-002, T-201, T-202; the review thread on `CaptureStore.ets` in PR #1.

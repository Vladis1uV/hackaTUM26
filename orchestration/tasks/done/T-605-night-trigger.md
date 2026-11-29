# T-605 Night trigger: the demo button and a scheduled job

- Track: actions
- Owner: @Vladis1uV
- Status: done (button only; the scheduled job was dropped by @Vladis1uV, see report T-604)
- Depends on: T-603.

## Goal
The night run starts from "Run night now" in Demo setup (for the demo) and, if the emulator
allows it, by itself once a night while the device is idle and charging.

## Paths
`entry/src/main/ets/pages/DemoSetupPage.ets`, `entry/src/main/ets/workscheduler/` (a
`WorkSchedulerExtensionAbility`), `entry/src/main/module.json5`, `services/actions/NightRun.ets` (the call only).

## Acceptance
- [ ] "Run night now" runs `NightRun`, shows progress and the outcome (how many suggestions, or the error), and refreshes the widget.
- [ ] A work request (idle and charging, repeating about once a day) starts the same run. Say in the report whether it ran on the emulator and whether a model call finished inside it; if it is killed, note it in `PLATFORM_FACTS.md` and leave the demo on the button.
- [ ] Two runs at once are impossible (the second one reports that a run is in progress).
- [ ] `devecocli build` passes.
- [ ] Checked on: emulator.

## Out of scope
Changing what the run does.

## Pointers
`workScheduler` and `WorkSchedulerExtensionAbility` (Background Tasks Kit); `orchestration/PLATFORM_FACTS.md`.

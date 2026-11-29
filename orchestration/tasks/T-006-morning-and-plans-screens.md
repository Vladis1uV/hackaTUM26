# T-006 Morning and Plans screens

- Track: ui
- Owner: @Vladis1uV
- Status: to do
- Depends on: none to start (build the screens on the contract with sample items). The night-run items need T-206, T-207 and T-108; the input items (picker vs auto-watch) need T-210.

## Goal
The morning shows what matters: two short lists of tasks. Plans live in a menu, by group.
Every task and plan has two buttons, Done and Remind later.

## Paths
`entry/src/main/ets/pages/`, `entry/src/main/ets/components/`, `entry/src/main/resources/`
except `resources/base/profile/`.

## Acceptance
- [ ] Image input depends on the build: on the **system build (emulator)** there is no manual picker; captures appear by themselves from the gallery watcher (T-210), and a capture with simulated recognition shows a small "recognition simulated on the emulator" label. On the **ordinary build (phone)** the manual photo picker stays and uses the real Core Vision Kit OCR.
- [ ] Morning screen: "From last night" and "Earlier", at most 8 rows together, from `morningLists`. A row shows the title, the detail, the date when there is one, and the source of the capture.
- [ ] Plans screen, reached from the Morning screen: the groups from `plansByGroup` with a readable name each (Concerts, Films, Games, Cooking, Reading, Trips, Shopping, Sport, Learning, Other) and the number of plans; a group opens to its plans.
- [ ] Every row has Done and Remind later. Done removes the row. Remind later removes it from the morning lists until the next night run and says so in one line; on a plan it moves the plan up. Both are saved at once.
- [ ] A row with a date also offers "Add to calendar", using `CalendarService` as today. It does not close the task.
- [ ] The night-run button stays labelled as a simulation of the overnight run and calls `NightService`. Without a key it says the demo is not set up, as today; the stored and demo items are still shown.
- [ ] Demo data and the mock user's profile are labelled as simulated on screen. The note about what is sent to the model now names the profile as well.
- [ ] The Morning screen replaces the digest page as the place the notification and the Today screen lead to. The hidden Demo setup gesture moves to the Morning title and still works.
- [ ] `devecocli build` and `devecocli check lint` pass.
- [ ] Checked on both builds: on the **emulator (system build)** a photo added to the gallery appears as a capture with the simulated label, one night run, tasks and plans out, Done and Remind later, a second night run that lowers an ignored task; on the **phone (ordinary build)** the picker + real OCR path still works (by @Vladis1uV).

## Out of scope
Ranking rules (T-206), the model call (T-108), deleting the old digest code (T-107).

## Pointers
`model/Item.ets`; `DigestPage.ets` for the run button, the notices and the setup gesture;
`orchestration/SPEC.md`; T-210 for the watcher the system build calls; T-110 for the simulated label.

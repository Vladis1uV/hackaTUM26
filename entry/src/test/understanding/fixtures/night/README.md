# Night fixtures

Whole days to send to the night ranker (`OpenAiNightRanker`, one request per day), each with
what a sensible answer looks like. Written for task T-109; run against the model in T-104.

All people, accounts, venues and products are invented. There is no phone number and no
real address.

## Shape

One day per JSON file; the file name is the `id` plus `.json`.

```json
{
  "id": "day-1-weekend-gamer",
  "covers": ["event poster", "game release"],
  "note": "Why this day exists, for the reader; not an input.",
  "input": { "now": "...", "profile": { }, "captures": [ ], "known": [ ] },
  "expect": {
    "captures": {
      "game-release": { "type": "plan", "groups": ["games"], "importance": ["high"] },
      "advert-oat": { "type": "none" },
      "wg-note": { "type": "task", "alsoAccepted": ["plan"], "groups": ["shopping"], "importance": ["low", "mid"] }
    },
    "above": [["game-release", "recipe-reel"]],
    "updates": { "k-tax": ["mid", "high"] }
  }
}
```

- `input` is a complete `NightInput` (`model/Item.ets`), sent exactly as it is.
- `expect.captures` names every capture of the day.
- `above` and `updates` are optional.

## The days

| File | What it tests |
| --- | --- |
| `day-1-weekend-gamer` | Event poster, game release, recipe, missed call from Mum, work note, advert, a receipt, a climbing event; a profile that plays games and rarely cooks. |
| `day-2-same-day-cook` | The same captures and known items as day 1, with a profile that cooks every Saturday and never plays games. The recipe and the game release swap places. |
| `day-3-student-de-no-known` | German texts: homework with a deadline, a flea market and a concert poster, a missed call from grandma, an advert, a meme, a shopping list. **No known items.** |
| `day-4-busy-week-many-known` | Work deadlines, a parcel pickup, a meetup, a tax letter, an advert; ten known items, one of which the day makes more urgent. |
| `day-5-quiet-day-noise` | Almost nothing to do: noise, adverts, a joke, the weather. Only the dentist letter is a task. |

## Comparison rules

Apply them to the answer after the app's own validation (`readNightResult`). The answer
has `items` (each with a `captureId`, `type`, `group` and `importance`) and `updates`
(each with an `id` and `importance`).

1. **What a capture became.** Take the items whose `captureId` is the capture's id.
   - None: the capture became `none`.
   - Otherwise it became the `type` of its item with the highest importance. Only that item
     is checked in rules 2 and 3.
2. **Type.** The check passes when what the capture became equals `type`, or is listed in
   `alsoAccepted`.
3. **Group and importance.** Only checked when the capture became a task or a plan that
   `type` or `alsoAccepted` allows.
   - **Group:** for a plan whose expectation has `groups`, the plan's group must be one of
     them. A task's group is not checked.
   - **Importance:** it must fall in one of the listed bands:
     - `low`: below 0.4;
     - `mid`: from 0.4, below 0.6;
     - `high`: from 0.6.

     When `importance` is missing (only for `none`), there is nothing to check.
4. **Order.** For each pair `[a, b]` in `above`, the importance of what `a` became must be
   greater than that of `b`. A capture that became `none` counts as importance 0. So "a
   above b" also passes when b was dropped, and fails when a was dropped.
5. **Updates.** For each known id in `updates`, look for an update with that id. With one,
   its importance must fall in one of the bands. Without one, the item keeps its rank from
   `input.known` and that rank is checked instead.
6. **Result.** Every check counts once: one type check per capture, one group check and one
   importance check where rule 3 applies, one per `above` pair and one per `updates` entry.
   A day **passes** when all its checks pass. Report, per day, the number of checks passed
   out of the total and the checks that failed, with the actual values.

A model may make more than one item from a capture. Rule 1 looks only at the strongest one,
so an extra item is not an error.

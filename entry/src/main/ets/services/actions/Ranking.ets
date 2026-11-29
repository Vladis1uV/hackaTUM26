import {
  IGNORED_STEP, IMPORTANCE_THRESHOLD, Item, itemRank, KnownItem, MORNING_LIMIT, NightResult, PLAN_GROUPS, PLAN_LIMIT,
  PlanGroup, RankedItem, REMIND_LATER_STEP
} from '../../model/Item';
import { clamp } from '../../data/ItemValidation';

/**
 * The rules the user's answers and the night run apply to tasks and plans. Pure functions,
 * no Kit, so every rule is covered by local unit tests. See orchestration/SPEC.md, "How the
 * night run ranks".
 */

/** When both morning lists have more than fit, "Earlier" keeps up to this many places. */
export const EARLIER_PLACES: number = 3;

/** The two morning lists, highest rank first. Together never more than MORNING_LIMIT. */
export interface MorningLists {
  fromLastNight: Item[];
  earlier: Item[];
}

/** The open plans of one group, highest rank first. */
export interface GroupedPlans {
  group: PlanGroup;
  plans: Item[];
}

/** Highest rank first; on equal ranks the newer run day first, then the order in the store. */
export function byRank(items: Item[]): Item[] {
  return items.slice().sort((a: Item, b: Item) => {
    const difference: number = itemRank(b) - itemRank(a);
    if (difference !== 0) {
      return difference;
    }
    return a.runDay === b.runDay ? 0 : (a.runDay < b.runDay ? 1 : -1);
  });
}

function isOpen(item: Item): boolean {
  return item.status === 'open';
}

/** The newest run day among the items, or '' when there are none. Days are YYYY-MM-DD, so they sort as text. */
export function newestRunDay(items: Item[]): string {
  let newest: string = '';
  for (const item of items) {
    if (item.runDay > newest) {
      newest = item.runDay;
    }
  }
  return newest;
}

/**
 * The tasks for the morning. "From last night": open, not snoozed tasks of the newest run
 * day ranked at least IMPORTANCE_THRESHOLD. "Earlier": open, not snoozed tasks of older run
 * days. At most MORNING_LIMIT together; when both have more than fit, "Earlier" keeps up to
 * EARLIER_PLACES places and "From last night" gets the rest.
 */
export function morningLists(items: Item[]): MorningLists {
  const newest: string = newestRunDay(items);
  const tasks: Item[] = byRank(items.filter((item: Item) => isOpen(item) && item.type === 'task' && !item.snoozed));
  const fromLastNight: Item[] =
    tasks.filter((item: Item) => item.runDay === newest && itemRank(item) >= IMPORTANCE_THRESHOLD);
  const earlier: Item[] = tasks.filter((item: Item) => item.runDay < newest);
  const lastNightCount: number = Math.min(fromLastNight.length,
    MORNING_LIMIT - Math.min(earlier.length, EARLIER_PLACES));
  const earlierCount: number = Math.min(earlier.length, MORNING_LIMIT - lastNightCount);
  return { fromLastNight: fromLastNight.slice(0, lastNightCount), earlier: earlier.slice(0, earlierCount) };
}

/** The open plans by group, in PLAN_GROUPS order, ranked inside a group. Empty groups are left out. */
export function plansByGroup(items: Item[]): GroupedPlans[] {
  const plans: Item[] = byRank(items.filter((item: Item) => isOpen(item) && item.type === 'plan'));
  const groups: GroupedPlans[] = [];
  for (const group of PLAN_GROUPS) {
    const inGroup: Item[] = plans.filter((item: Item) => item.group === group);
    if (inGroup.length > 0) {
      groups.push({ group: group, plans: inGroup });
    }
  }
  return groups;
}

function openItem(items: Item[], id: string): Item | undefined {
  return items.find((item: Item) => item.id === id && isOpen(item));
}

/** Done: the task or plan is closed for good. Changes `items` in place; false when there was no open item with that id. */
export function markDone(items: Item[], id: string): boolean {
  const item: Item | undefined = openItem(items, id);
  if (item === undefined) {
    return false;
  }
  item.status = 'done';
  item.shown = false;
  item.snoozed = false;
  return true;
}

/**
 * Remind later: the rank goes up by REMIND_LATER_STEP and the item is hidden until the next
 * night run. Changes `items` in place; false when there was no open item with that id.
 */
export function remindLater(items: Item[], id: string): boolean {
  const item: Item | undefined = openItem(items, id);
  if (item === undefined) {
    return false;
  }
  item.adjust = clamp(item.adjust + REMIND_LATER_STEP, -1, 1);
  item.snoozed = true;
  return true;
}

function copyOf(item: Item): Item {
  return {
    id: item.id,
    captureId: item.captureId,
    type: item.type,
    group: item.group,
    title: item.title,
    detail: item.detail,
    start: item.start,
    importance: item.importance,
    adjust: item.adjust,
    runDay: item.runDay,
    shown: item.shown,
    snoozed: item.snoozed,
    status: item.status,
    demo: item.demo
  };
}

/** A new id, unique among `taken`, the same for the same input. */
function newItemId(runDay: string, captureId: string, taken: Set<string>): string {
  const base: string = `item-${runDay}-${captureId}`;
  let id: string = base;
  for (let n = 2; taken.has(id); n++) {
    id = `${base}-${n}`;
  }
  taken.add(id);
  return id;
}

function itemFrom(ranked: RankedItem, id: string, runDay: string): Item {
  return {
    id: id,
    captureId: ranked.captureId,
    type: ranked.type,
    group: ranked.type === 'plan' ? ranked.group : 'other',
    title: ranked.title,
    detail: ranked.detail,
    start: ranked.start,
    importance: clamp(ranked.importance, 0, 1),
    adjust: 0,
    runDay: runDay,
    shown: false,
    snoozed: false,
    status: 'open'
  };
}

/**
 * One night run, applied to the stored items. Returns new items; `items` is not changed.
 * `captureIds` are the captures sent to the model; an item for any other capture is ignored.
 * In this order:
 * 1. every open task that was shown and not snoozed loses IGNORED_STEP (shown and ignored);
 * 2. `shown` and `snoozed` are cleared on every item;
 * 3. each update replaces the importance of its open item; `adjust` is kept;
 * 4. each ranked item becomes a new open item with `adjust` 0 and the given run day;
 * 5. when more than PLAN_LIMIT plans are open, the lowest ranked are removed;
 * 6. the tasks `morningLists` now returns get `shown`.
 */
export function applyNight(items: Item[], result: NightResult, captureIds: string[], runDay: string): Item[] {
  let next: Item[] = items.map(copyOf);

  for (const item of next) {
    if (isOpen(item) && item.type === 'task' && item.shown && !item.snoozed) {
      item.adjust = clamp(item.adjust - IGNORED_STEP, -1, 1);
    }
    item.shown = false;
    item.snoozed = false;
  }

  for (const update of result.updates) {
    const item: Item | undefined = openItem(next, update.id);
    if (item !== undefined) {
      item.importance = clamp(update.importance, 0, 1);
    }
  }

  const taken: Set<string> = new Set<string>(next.map((item: Item) => item.id));
  for (const ranked of result.items) {
    if (captureIds.includes(ranked.captureId)) {
      next.push(itemFrom(ranked, newItemId(runDay, ranked.captureId, taken), runDay));
    }
  }

  const openPlans: Item[] = byRank(next.filter((item: Item) => isOpen(item) && item.type === 'plan'));
  if (openPlans.length > PLAN_LIMIT) {
    const dropped: Set<string> = new Set<string>(openPlans.slice(PLAN_LIMIT).map((item: Item) => item.id));
    next = next.filter((item: Item) => !dropped.has(item.id));
  }

  const lists: MorningLists = morningLists(next);
  const shown: Set<string> = new Set<string>(lists.fromLastNight.concat(lists.earlier).map((item: Item) => item.id));
  for (const item of next) {
    item.shown = shown.has(item.id);
  }
  return next;
}

/** The open items, as the model sees them for ranking again. Done items are never sent. */
export function knownItems(items: Item[]): KnownItem[] {
  return byRank(items.filter(isOpen)).map((item: Item): KnownItem => {
    return { id: item.id, type: item.type, title: item.title, rank: itemRank(item) };
  });
}

import { Item, itemRank, MORNING_LIMIT, IMPORTANCE_THRESHOLD, PLAN_GROUPS, PlanGroup, REMIND_LATER_STEP } from '../model/Item';
import { GroupedPlans, MorningLists } from './ItemFormat';

/*
 * TEMPORARY (T-006, before T-206 and T-207 are merged).
 *
 * The Morning and Plans screens are built on the Item contract before the store, the ranking
 * rules and the mock user's items exist. These stand-ins follow the rules of T-206 closely
 * enough to fill the screens; they are replaced by `morningLists`, `plansByGroup`,
 * `markDone`, `remindLater` (T-206) and `withDemoItems` (T-207) when those are merged,
 * and this file is deleted then.
 */

const DAY_MS: number = 24 * 60 * 60 * 1000;

function byRank(a: Item, b: Item): number {
  return itemRank(b) - itemRank(a);
}

function localDay(millis: number): string {
  const d: Date = new Date(millis);
  const mm: string = `${d.getMonth() + 1}`.padStart(2, '0');
  const dd: string = `${d.getDate()}`.padStart(2, '0');
  return `${d.getFullYear()}-${mm}-${dd}`;
}

function localDateTime(millis: number, hour: number): string {
  return `${localDay(millis)}T${`${hour}`.padStart(2, '0')}:00`;
}

export function previewMorningLists(items: Item[]): MorningLists {
  const tasks: Item[] = items.filter((i: Item) => i.type === 'task' && i.status === 'open' && !i.snoozed);
  let newest: string = '';
  tasks.forEach((i: Item) => {
    if (i.runDay > newest) {
      newest = i.runDay;
    }
  });
  const fresh: Item[] = tasks.filter((i: Item) => i.runDay === newest && itemRank(i) >= IMPORTANCE_THRESHOLD).sort(byRank);
  const older: Item[] = tasks.filter((i: Item) => i.runDay !== newest).sort(byRank);
  const earlierPlaces: number = fresh.length + older.length > MORNING_LIMIT ?
    Math.min(older.length, Math.max(3, MORNING_LIMIT - fresh.length)) : older.length;
  return {
    fromLastNight: fresh.slice(0, MORNING_LIMIT - earlierPlaces),
    earlier: older.slice(0, earlierPlaces)
  };
}

export function previewPlansByGroup(items: Item[]): GroupedPlans[] {
  const result: GroupedPlans[] = [];
  PLAN_GROUPS.forEach((group: PlanGroup) => {
    const plans: Item[] = items.filter((i: Item) => i.type === 'plan' && i.status === 'open' && i.group === group)
      .sort(byRank);
    if (plans.length > 0) {
      result.push({ group: group, plans: plans });
    }
  });
  return result;
}

export function previewMarkDone(items: Item[], id: string): boolean {
  const item: Item | undefined = items.find((i: Item) => i.id === id);
  if (item === undefined || item.status === 'done') {
    return false;
  }
  item.status = 'done';
  return true;
}

export function previewRemindLater(items: Item[], id: string): boolean {
  const item: Item | undefined = items.find((i: Item) => i.id === id);
  if (item === undefined || item.status === 'done') {
    return false;
  }
  item.adjust = Math.min(1, item.adjust + REMIND_LATER_STEP);
  item.snoozed = true;
  return true;
}

interface SampleSpec {
  type: 'task' | 'plan';
  group: PlanGroup;
  title: string;
  detail: string;
  daysAgo: number;
  inDays: number;
  hour: number;
  importance: number;
}

const SAMPLES: SampleSpec[] = [
  { type: 'task', group: 'other', title: 'Call Mum back', detail: 'She called twice yesterday evening.', daysAgo: 0, inDays: -1, hour: 0, importance: 0.85 },
  { type: 'task', group: 'other', title: 'Hand in the statistics homework', detail: 'Due on Moodle before the lecture.', daysAgo: 0, inDays: 2, hour: 10, importance: 0.8 },
  { type: 'task', group: 'other', title: 'Pay the electricity bill', detail: 'The reminder letter came on Monday.', daysAgo: 0, inDays: -1, hour: 0, importance: 0.65 },
  { type: 'task', group: 'other', title: 'Reply to Jonas about Sunday', detail: 'He asked whether the hike is still on.', daysAgo: 2, inDays: -1, hour: 0, importance: 0.55 },
  { type: 'task', group: 'other', title: 'Return the library book', detail: 'Overdue since Friday.', daysAgo: 3, inDays: -1, hour: 0, importance: 0.5 },
  { type: 'task', group: 'other', title: 'Book a haircut', detail: '', daysAgo: 5, inDays: -1, hour: 0, importance: 0.3 },
  { type: 'plan', group: 'concerts', title: 'The Paper Lanterns at the Old Tram Depot', detail: 'Poster from the U-Bahn.', daysAgo: 1, inDays: 12, hour: 20, importance: 0.75 },
  { type: 'plan', group: 'concerts', title: 'Jazz brunch at Unterfahrt', detail: '', daysAgo: 6, inDays: -1, hour: 0, importance: 0.4 },
  { type: 'plan', group: 'games', title: 'Try the new co-op game with Lena', detail: 'Weekend evening.', daysAgo: 2, inDays: -1, hour: 0, importance: 0.7 },
  { type: 'plan', group: 'films', title: 'See the Wim Wenders retrospective', detail: 'Filmmuseum, until mid-December.', daysAgo: 4, inDays: -1, hour: 0, importance: 0.45 },
  { type: 'plan', group: 'cooking', title: 'Cook the miso aubergine recipe', detail: 'From a saved reel.', daysAgo: 3, inDays: -1, hour: 0, importance: 0.5 },
  { type: 'plan', group: 'trips', title: 'Day trip to Lake Tegernsee', detail: '', daysAgo: 8, inDays: -1, hour: 0, importance: 0.35 },
  { type: 'plan', group: 'sport', title: 'Bouldering at Kletterkeller Nord', detail: 'Routesetting jam on Thursday.', daysAgo: 1, inDays: 4, hour: 18, importance: 0.6 }
];

/** Sample tasks and plans from earlier days, all `demo: true`, so the screens have something to show. */
export function previewSampleItems(now: number): Item[] {
  return SAMPLES.map((s: SampleSpec, i: number): Item => {
    return {
      id: `preview-${i + 1}`,
      captureId: '',
      type: s.type,
      group: s.group,
      title: s.title,
      detail: s.detail,
      start: s.inDays >= 0 ? localDateTime(now + s.inDays * DAY_MS, s.hour) : '',
      importance: s.importance,
      adjust: 0,
      runDay: localDay(now - s.daysAgo * DAY_MS),
      shown: false,
      snoozed: false,
      status: 'open',
      demo: true
    };
  });
}

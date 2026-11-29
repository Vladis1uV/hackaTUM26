import { Item, ItemType, PlanGroup } from '../model/Item';

/**
 * Tasks and plans the mock user "saved" on earlier days, so the Morning and Plans screens are
 * full before the first night run and without a model key. All of it is invented, marked
 * `demo: true` and labelled as simulated on screen.
 */

/** Ids of demo items start with this. */
export const DEMO_ITEM_ID_PREFIX: string = 'demo-item-';

const DAY_MS: number = 24 * 60 * 60 * 1000;

interface DemoItemSeed {
  type: ItemType;
  group: PlanGroup;
  title: string;
  detail: string;
  /** Days before `now` of the night run that made it. */
  daysAgo: number;
  importance: number;
  /** Days after `now` and the time of a dated item, or a negative day for none. */
  startInDays: number;
  startTime: string;
}

const SEEDS: DemoItemSeed[] = [
  // Tasks
  {
    type: 'task', group: 'other', title: 'Book the dentist check-up', detail: 'The practice asked to call before Friday.',
    daysAgo: 1, importance: 0.8, startInDays: -1, startTime: ''
  },
  {
    type: 'task', group: 'other', title: 'Return the climbing shoes', detail: 'The 30-day return window ends soon.',
    daysAgo: 2, importance: 0.7, startInDays: 3, startTime: '18:00'
  },
  {
    type: 'task', group: 'other', title: 'Pay the electricity bill', detail: 'Due at the end of the month.',
    daysAgo: 3, importance: 0.9, startInDays: -1, startTime: ''
  },
  {
    type: 'task', group: 'other', title: 'Send Lea the hiking photos', detail: 'Promised after the Herzogstand trip.',
    daysAgo: 2, importance: 0.4, startInDays: -1, startTime: ''
  },
  {
    type: 'task', group: 'other', title: 'Renew the library card', detail: 'Expires next week.',
    daysAgo: 4, importance: 0.3, startInDays: -1, startTime: ''
  },
  {
    type: 'task', group: 'other', title: 'Buy a birthday present for Jonas', detail: 'Party on Saturday evening.',
    daysAgo: 1, importance: 0.6, startInDays: 4, startTime: '19:00'
  },
  // Plans
  {
    type: 'plan', group: 'concerts', title: 'Hollow Pines live', detail: 'Folk trio, small venue in the old town.',
    daysAgo: 3, importance: 0.7, startInDays: 12, startTime: '20:00'
  },
  {
    type: 'plan', group: 'concerts', title: 'Jazz brunch at the harbour', detail: 'Sunday mornings in December.',
    daysAgo: 5, importance: 0.3, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'films', title: 'Watch "The Long Tide"', detail: 'Recommended by a colleague.',
    daysAgo: 4, importance: 0.4, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'films', title: 'Open-air cinema rerun', detail: 'Classic films on Thursdays.',
    daysAgo: 6, importance: 0.2, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'games', title: 'Try the new co-op game with friends', detail: 'For a Saturday evening.',
    daysAgo: 2, importance: 0.8, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'games', title: 'Board game café quiz night', detail: 'First Friday of the month.',
    daysAgo: 5, importance: 0.5, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'cooking', title: 'Cook miso butter noodles', detail: 'Five minutes; saved from a reel.',
    daysAgo: 1, importance: 0.6, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'cooking', title: 'Make dumplings from scratch', detail: 'Needs an afternoon.',
    daysAgo: 6, importance: 0.3, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'reading', title: 'Read "Rivers of Glass"', detail: 'A novel a friend lent.',
    daysAgo: 4, importance: 0.3, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'trips', title: 'Herzogstand loop from Walchensee', detail: '4 h, 900 m; go after 11 when icy.',
    daysAgo: 3, importance: 0.7, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'trips', title: 'Weekend in Salzburg', detail: 'Christmas market season.',
    daysAgo: 6, importance: 0.5, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'shopping', title: 'New rain jacket', detail: 'The old one leaks at the seams.',
    daysAgo: 5, importance: 0.4, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'sport', title: 'Bouldering comp at Kletterkeller', detail: 'Open category, sign-up on site.',
    daysAgo: 2, importance: 0.6, startInDays: -1, startTime: ''
  },
  {
    type: 'plan', group: 'learning', title: 'Beginner pottery course', detail: 'Six Wednesday evenings.',
    daysAgo: 6, importance: 0.2, startInDays: -1, startTime: ''
  }
];

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

/** The local day of `millis`, YYYY-MM-DD. */
export function localDay(millis: number): string {
  const date: Date = new Date(millis);
  return `${date.getFullYear()}-${twoDigits(date.getMonth() + 1)}-${twoDigits(date.getDate())}`;
}

/** The demo items, with run days and dates relative to `now` (epoch milliseconds). */
export function demoItems(now: number): Item[] {
  return SEEDS.map((seed: DemoItemSeed, index: number): Item => {
    return {
      id: `${DEMO_ITEM_ID_PREFIX}${index + 1}`,
      captureId: '',
      type: seed.type,
      group: seed.type === 'plan' ? seed.group : 'other',
      title: seed.title,
      detail: seed.detail,
      start: seed.startInDays >= 0 ? `${localDay(now + seed.startInDays * DAY_MS)}T${seed.startTime}` : '',
      importance: seed.importance,
      adjust: 0,
      runDay: localDay(now - seed.daysAgo * DAY_MS),
      shown: false,
      snoozed: false,
      status: 'open',
      demo: true
    };
  });
}

/**
 * Returns the items with the demo items added in front. A demo item that is already there,
 * open or done, is kept as it is, so loading twice neither doubles them nor undoes Done.
 */
export function withDemoItems(items: Item[], now: number): Item[] {
  const present: Set<string> = new Set<string>(items.map((item: Item) => item.id));
  return demoItems(now).filter((item: Item) => !present.has(item.id)).concat(items);
}

/**
 * Returns the items without demo data: the demo items and anything else marked `demo: true`,
 * such as items made from simulated calls. Only that flag decides, so a real item is never
 * taken along.
 */
export function withoutDemoItems(items: Item[]): Item[] {
  return items.filter((item: Item) => item.demo !== true);
}

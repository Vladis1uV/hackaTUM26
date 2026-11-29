/**
 * The night run turns what was saved during the day into items: tasks, shown in the morning,
 * and plans, kept in groups. This file is the contract between the tracks for that flow.
 */

/** A task is something to do soon ("call Mum back"). A plan is something to do some time ("go to a concert"). */
export type ItemType = 'task' | 'plan';

export const ITEM_TYPES: ItemType[] = ['task', 'plan'];

/** The groups a plan can belong to. The model must answer with one of these; anything else becomes 'other'. */
export type PlanGroup =
  'concerts' | 'films' | 'games' | 'cooking' | 'reading' | 'trips' | 'shopping' | 'sport' | 'learning' | 'other';

export const PLAN_GROUPS: PlanGroup[] =
  ['concerts', 'films', 'games', 'cooking', 'reading', 'trips', 'shopping', 'sport', 'learning', 'other'];

export type ItemStatus = 'open' | 'done';

export const ITEM_STATUSES: ItemStatus[] = ['open', 'done'];

/** At most this many tasks are shown in the morning, both lists together. */
export const MORNING_LIMIT: number = 8;

/** A task from the last night run is shown in the first list only from this rank. */
export const IMPORTANCE_THRESHOLD: number = 0.6;

/** At most this many open plans are kept; the lowest ranked are dropped. */
export const PLAN_LIMIT: number = 30;

/** "Remind later" raises the rank by this much. */
export const REMIND_LATER_STEP: number = 0.15;

/** A task that was shown and got no answer before the next night run loses this much. */
export const IGNORED_STEP: number = 0.1;

/** One task or plan. Empty strings mean "unknown". */
export interface Item {
  id: string;
  /** The capture this came from; empty for demo data that has none. */
  captureId: string;
  type: ItemType;
  /** The plan's group; 'other' for a task. */
  group: PlanGroup;
  title: string;
  detail: string;
  /** A local date-time written YYYY-MM-DDTHH:MM, or empty. */
  start: string;
  /** What the model said, from 0 to 1. The night run may replace it. */
  importance: number;
  /** What the user's answers added or took away. Only the app changes it. */
  adjust: number;
  /** The local day, YYYY-MM-DD, of the night run that created the item. */
  runDay: string;
  /** True while the task is in the lists chosen by the last night run. */
  shown: boolean;
  /** True after "Remind later": hidden until the next night run. */
  snoozed: boolean;
  status: ItemStatus;
  /** True for artificial data. Removing demo data must never touch an item without it. */
  demo?: boolean;
}

/** What is known about the person. In this app it belongs to a mock user and is labelled as such. */
export interface UserProfile {
  likes: string[];
  routine: string[];
  habits: string[];
}

/** One saved text handed to the model. */
export interface NightCapture {
  id: string;
  source: string;
  /** The local day and time it was saved, YYYY-MM-DDTHH:MM. */
  savedAt: string;
  text: string;
}

/** An open item handed to the model so that it can be ranked again. */
export interface KnownItem {
  id: string;
  type: ItemType;
  title: string;
  rank: number;
}

/** Everything one night run sends to the model, in one request. */
export interface NightInput {
  /** The current local date-time, YYYY-MM-DDTHH:MM. */
  now: string;
  profile: UserProfile;
  captures: NightCapture[];
  known: KnownItem[];
}

/** A new item the model made from one capture. A capture with nothing to do gets none. */
export interface RankedItem {
  captureId: string;
  type: ItemType;
  group: PlanGroup;
  title: string;
  detail: string;
  start: string;
  importance: number;
}

/** A new importance for an item that already exists. */
export interface RankUpdate {
  id: string;
  importance: number;
}

export interface NightResult {
  items: RankedItem[];
  updates: RankUpdate[];
}

/** Ranks one day's captures in a single model call. Implementations name the provider. */
export interface NightRanker {
  /**
   * Returns a validated result, or throws an Error whose message can be shown as it is.
   * Items for unknown captures, updates for unknown ids and values out of range never reach the caller.
   */
  rank(input: NightInput, apiKey: string): Promise<NightResult>;
}

/** The rank everything is ordered by: the model's importance plus the user's answers, kept between 0 and 1. */
export function itemRank(item: Item): number {
  return Math.min(1, Math.max(0, item.importance + item.adjust));
}

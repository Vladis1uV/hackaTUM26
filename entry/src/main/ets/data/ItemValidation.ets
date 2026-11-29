import { isLocalDateTime } from '../model/Capture';
import { Item, ITEM_STATUSES, ITEM_TYPES, PLAN_GROUPS } from '../model/Item';
import { ListRead, ListText, readListText } from './InboxRecovery';

const LOCAL_DAY: RegExp = new RegExp('^\\d{4}-\\d{2}-\\d{2}$');

/** Keeps a number between `low` and `high`. */
export function clamp(value: number, low: number, high: number): number {
  return Math.min(high, Math.max(low, value));
}

/**
 * True for a real local day written YYYY-MM-DD. The shape alone is not enough: 2026-99-99
 * would sort as the newest run day and push every real task of the last night to "Earlier".
 */
export function isLocalDay(value: string): boolean {
  if (typeof value !== 'string' || !LOCAL_DAY.test(value)) {
    return false;
  }
  const year: number = Number.parseInt(value.substring(0, 4), 10);
  const month: number = Number.parseInt(value.substring(5, 7), 10);
  const day: number = Number.parseInt(value.substring(8, 10), 10);
  if (month < 1 || month > 12 || day < 1) {
    return false;
  }
  const leap: boolean = (year % 4 === 0 && year % 100 !== 0) || year % 400 === 0;
  const lengths: number[] = [31, leap ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  return day <= lengths[month - 1];
}

function isFiniteNumber(value: number): boolean {
  return typeof value === 'number' && Number.isFinite(value);
}

function isItem(entry: Item): boolean {
  if (typeof entry !== 'object' || Array.isArray(entry)) {
    return false;
  }
  return typeof entry.id === 'string' && entry.id.length > 0 &&
    typeof entry.title === 'string' && entry.title.trim().length > 0 &&
    ITEM_TYPES.includes(entry.type) && ITEM_STATUSES.includes(entry.status) &&
    isFiniteNumber(entry.importance) && isLocalDay(entry.runDay);
}

/**
 * The usable form of a stored item. Fields that are safe to repair are repaired: an unknown
 * group becomes 'other' (always 'other' for a task), a missing text becomes '', a start that
 * is not a local date-time becomes '', the numbers are kept in range, and only `true` marks
 * demo data, so a damaged flag can never make a real item disappear when demo data is removed.
 */
function repaired(entry: Item): Item {
  return {
    id: entry.id,
    captureId: typeof entry.captureId === 'string' ? entry.captureId : '',
    type: entry.type,
    group: entry.type === 'plan' && PLAN_GROUPS.includes(entry.group) ? entry.group : 'other',
    title: entry.title.trim(),
    detail: typeof entry.detail === 'string' ? entry.detail : '',
    start: typeof entry.start === 'string' && isLocalDateTime(entry.start) ? entry.start : '',
    importance: clamp(entry.importance, 0, 1),
    adjust: isFiniteNumber(entry.adjust) ? clamp(entry.adjust, -1, 1) : 0,
    runDay: entry.runDay,
    shown: entry.shown === true,
    snoozed: entry.snoozed === true,
    status: entry.status,
    demo: entry.demo === true ? true : undefined
  };
}

/**
 * Turns whatever JSON.parse returned for `items.json` into items the app can trust. Usable
 * records are kept and repaired; the rest are dropped, so one bad entry costs neither the
 * morning lists nor the whole file. No Kit is imported here.
 */
export function readItems(parsed: Object | null): ListRead<Item> {
  if (!Array.isArray(parsed)) {
    return { entries: [], dropped: 0, isList: false };
  }
  const entries: (Item | null)[] = parsed as (Item | null)[];
  const items: Item[] = [];
  const ids: Set<string> = new Set<string>();
  for (let i = 0; i < entries.length; i++) {
    const entry: Item | null = entries[i];
    // A second record with the same id is dropped: Done and Remind later act on one item.
    if (entry !== null && isItem(entry) && !ids.has(entry.id)) {
      ids.add(entry.id);
      items.push(repaired(entry));
    }
  }
  return { entries: items, dropped: entries.length - items.length, isList: true };
}

/** Reads the text of `items.json`: corrupt text is reported so the file is set aside, not overwritten. */
export function readItemsText(text: string): ListText<Item> {
  return readListText<Item>(text, readItems, 'an item');
}

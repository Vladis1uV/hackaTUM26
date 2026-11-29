import { Capture } from '../model/Capture';
import { HistoryText } from '../model/History';
import { HISTORY_DAYS } from '../model/Night';
import { ListRead, ListText, readListText } from './InboxRecovery';

/**
 * The rules of the 30-day history (T-602), without Kit imports so they are unit-tested:
 * which texts belong to it, the cap on what is sent, and reading the stored file.
 */

/** At most this many history entries go to the model in one night request (newest kept). */
export const HISTORY_SEND_LIMIT: number = 150;

/** And at most this many characters of history text, so the request stays small. */
export const HISTORY_SEND_CHARS: number = 15000;

const DAY_MS: number = 24 * 60 * 60 * 1000;
const LOCAL_DAY: RegExp = new RegExp('^\\d{4}-\\d{2}-\\d{2}$');

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

/** The local day of `millis`, YYYY-MM-DD. */
export function localDay(millis: number): string {
  const date: Date = new Date(millis);
  return `${date.getFullYear()}-${twoDigits(date.getMonth() + 1)}-${twoDigits(date.getDate())}`;
}

/** The first day that still belongs to the history of `now`: HISTORY_DAYS days before today. */
export function firstHistoryDay(now: number): string {
  return localDay(now - HISTORY_DAYS * DAY_MS);
}

/** Keeps the entries of the last HISTORY_DAYS days, today included; days sort as text. */
export function withinHistory(entries: HistoryText[], now: number): HistoryText[] {
  const first: string = firstHistoryDay(now);
  const today: string = localDay(now);
  return entries.filter((entry: HistoryText) => entry.day >= first && entry.day <= today);
}

/** A capture whose text was read, as a history entry. */
export function historyOf(capture: Capture): HistoryText {
  return { day: localDay(capture.createdAt), source: capture.source, text: capture.text, demo: false };
}

/**
 * The history the model judges `now`'s day against: the read captures and the stored entries
 * (the demo month) of the last HISTORY_DAYS days before today, newest first. Today's captures
 * are left out: they are the day being judged.
 */
export function historyBefore(captures: Capture[], stored: HistoryText[], now: number): HistoryText[] {
  const today: string = localDay(now);
  const fromCaptures: HistoryText[] = captures
    .filter((c: Capture) => c.status === 'read' && c.text.trim().length > 0)
    .map(historyOf);
  return withinHistory(fromCaptures.concat(stored), now)
    .filter((entry: HistoryText) => entry.day < today)
    .sort((a: HistoryText, b: HistoryText) => a.day < b.day ? 1 : (a.day > b.day ? -1 : 0));
}

/**
 * What of `history` (newest first) is sent: at most HISTORY_SEND_LIMIT entries and
 * HISTORY_SEND_CHARS characters of text, keeping the newest. An entry that would pass the
 * character cap is left out, and so is everything older.
 */
export function capHistory(history: HistoryText[]): HistoryText[] {
  const sent: HistoryText[] = [];
  let chars: number = 0;
  for (const entry of history) {
    if (sent.length >= HISTORY_SEND_LIMIT || chars + entry.text.length > HISTORY_SEND_CHARS) {
      break;
    }
    sent.push(entry);
    chars += entry.text.length;
  }
  return sent;
}

/** The stored entries without the demo month; only `demo: true` entries are removed. */
export function withoutDemoMonth(entries: HistoryText[]): HistoryText[] {
  return entries.filter((entry: HistoryText) => entry.demo !== true);
}

function isHistoryText(entry: HistoryText): boolean {
  return entry !== null && typeof entry === 'object' && !Array.isArray(entry) &&
    typeof entry.day === 'string' && LOCAL_DAY.test(entry.day) &&
    (entry.source === 'photo' || entry.source === 'screenshot') &&
    typeof entry.text === 'string' && entry.text.trim().length > 0;
}

/** Reads parsed `history.json`: usable entries are kept, with `demo` true only when it is `true`. */
export function readHistory(parsed: Object | null): ListRead<HistoryText> {
  if (!Array.isArray(parsed)) {
    return { entries: [], dropped: 0, isList: false };
  }
  const raw: (HistoryText | null)[] = parsed as (HistoryText | null)[];
  const entries: HistoryText[] = [];
  for (const entry of raw) {
    if (entry !== null && isHistoryText(entry)) {
      entries.push({ day: entry.day, source: entry.source, text: entry.text, demo: entry.demo === true });
    }
  }
  return { entries: entries, dropped: raw.length - entries.length, isList: true };
}

/** Reads the text of `history.json`; corrupt text is reported so the file is set aside. */
export function readHistoryText(text: string): ListText<HistoryText> {
  return readListText<HistoryText>(text, readHistory, 'a history entry');
}

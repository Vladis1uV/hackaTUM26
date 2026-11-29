import { CallerStats, CallRecord } from './Calls';
import { HistoryText } from './History';

/**
 * The night run of CP-05: one model call judges the day against the person's last 30 days.
 * T-602 adds the constants; T-603 adds `NightRequest` and `Suggestion` (CONTRACTS.md, CP-05).
 */

/** A suggestion is shown from this "unusual" score. */
export const UNUSUAL_THRESHOLD: number = 0.5;

/** The widget shows at most this many suggestions. */
export const WIDGET_LIMIT: number = 3;

/** How many days of history the model judges against. */
export const HISTORY_DAYS: number = 30;


/** One of the day's captures as the model sees it. */
export interface NightCapture {
  id: string;
  source: 'photo' | 'screenshot';
  /** Local YYYY-MM-DDTHH:MM. */
  savedAt: string;
  text: string;
}

/** What one night run sends: the day's new items, and the person's last 30 days. */
export interface NightRequest {
  /** Local YYYY-MM-DDTHH:MM. */
  now: string;
  day: NightDay;
  history: NightHistory;
}

export interface NightDay {
  captures: NightCapture[];
  calls: CallRecord[];
}

export interface NightHistory {
  texts: HistoryText[];
  callers: CallerStats[];
}

export type SuggestionStatus = 'open' | 'dismissed' | 'done';

/** One thing that is unusual for this person, with what its buttons need (CONTRACTS.md, CP-05). */
export interface Suggestion {
  id: string;
  /** The capture or call it is about. */
  sourceId: string;
  source: 'photo' | 'screenshot' | 'call';
  title: string;
  why: string;
  /** From 0 (ordinary for them) to 1 (never seen). */
  unusual: number;
  /** Local YYYY-MM-DDTHH:MM, or ''. A start gives "Add to calendar". */
  start: string;
  end: string;
  place: string;
  /** A web search query, never a URL; gives "Look it up". */
  searchQuery: string;
  /** From the call record, never from the model; a call gives "Call back". */
  callNumber: string;
  callName: string;
  /** The local day of the night run that made it, YYYY-MM-DD. */
  runDay: string;
  status: SuggestionStatus;
  demo: boolean;
}

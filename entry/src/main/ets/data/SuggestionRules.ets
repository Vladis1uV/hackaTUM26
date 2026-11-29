import { Suggestion, SuggestionStatus, UNUSUAL_THRESHOLD, WIDGET_LIMIT } from '../model/Night';
import { ListRead, ListText, readListText } from './InboxRecovery';

/** The suggestion rules of CONTRACTS.md (CP-05) without Kit imports, unit-tested. */

const STATUSES: SuggestionStatus[] = ['open', 'dismissed', 'done'];
const SOURCES: string[] = ['photo', 'screenshot', 'call'];

/** Open suggestions from UNUSUAL_THRESHOLD, most unusual first: what the app shows. */
export function shownSuggestions(all: Suggestion[]): Suggestion[] {
  return all.filter((s: Suggestion) => s.status === 'open' && s.unusual >= UNUSUAL_THRESHOLD)
    .sort((a: Suggestion, b: Suggestion) => b.unusual - a.unusual);
}

/** The first WIDGET_LIMIT of those: what the widget shows. */
export function widgetSuggestions(all: Suggestion[]): Suggestion[] {
  return shownSuggestions(all).slice(0, WIDGET_LIMIT);
}

/** Adds new suggestions, never a second one for a `sourceId` that already has one. */
export function withNewSuggestions(stored: Suggestion[], fresh: Suggestion[]): Suggestion[] {
  const known: Set<string> = new Set<string>(stored.map((s: Suggestion) => s.sourceId));
  const added: Suggestion[] = [];
  for (const s of fresh) {
    if (!known.has(s.sourceId)) {
      known.add(s.sourceId);
      added.push(s);
    }
  }
  return stored.concat(added);
}

/**
 * Sets the status of one open suggestion (`done` or `dismissed`). A status never goes back to
 * `open`. Changes `all` in place; false when there was no open suggestion with that id.
 */
export function closeSuggestion(all: Suggestion[], id: string, status: 'done' | 'dismissed'): boolean {
  const suggestion: Suggestion | undefined = all.find((s: Suggestion) => s.id === id && s.status === 'open');
  if (suggestion === undefined) {
    return false;
  }
  suggestion.status = status;
  return true;
}

function isSuggestion(s: Suggestion): boolean {
  return s !== null && typeof s === 'object' && typeof s.id === 'string' && s.id.length > 0 &&
    typeof s.sourceId === 'string' && SOURCES.includes(s.source) && typeof s.title === 'string' &&
    typeof s.why === 'string' && typeof s.unusual === 'number' && s.unusual >= 0 && s.unusual <= 1 &&
    typeof s.start === 'string' && typeof s.end === 'string' && typeof s.place === 'string' &&
    typeof s.searchQuery === 'string' && typeof s.callNumber === 'string' && typeof s.callName === 'string' &&
    typeof s.runDay === 'string' && STATUSES.includes(s.status);
}

/** Reads parsed `suggestions.json`; `demo` is true only when it is `true`. */
export function readSuggestions(parsed: Object | null): ListRead<Suggestion> {
  if (!Array.isArray(parsed)) {
    return { entries: [], dropped: 0, isList: false };
  }
  const raw: (Suggestion | null)[] = parsed as (Suggestion | null)[];
  const entries: Suggestion[] = [];
  for (const s of raw) {
    if (s !== null && isSuggestion(s)) {
      s.demo = s.demo === true;
      entries.push(s);
    }
  }
  return { entries: entries, dropped: raw.length - entries.length, isList: true };
}

export function readSuggestionsText(text: string): ListText<Suggestion> {
  return readListText<Suggestion>(text, readSuggestions, 'a suggestion');
}

/** Reads parsed `night-sent.json`: the ids of the captures and calls already sent. */
export function readSentIds(parsed: Object | null): ListRead<string> {
  if (!Array.isArray(parsed)) {
    return { entries: [], dropped: 0, isList: false };
  }
  const raw: Object[] = parsed as Object[];
  const entries: string[] = raw.filter((id: Object) => typeof id === 'string' && (id as string).length > 0)
    .map((id: Object) => id as string);
  return { entries: entries, dropped: raw.length - entries.length, isList: true };
}

export function readSentIdsText(text: string): ListText<string> {
  return readListText<string>(text, readSentIds, 'an id');
}

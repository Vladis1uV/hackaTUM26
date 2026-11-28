import { Suggestion } from '../model/Capture';

/** 2026-12-12T20:00 as 2026-12-12 20:00. */
function readable(localDateTime: string): string {
  return localDateTime.replace('T', ' ');
}

/** Start and, when known, end of a suggestion; empty when the model found no date. */
export function suggestionWhen(suggestion: Suggestion): string {
  if (suggestion.start.length === 0) {
    return '';
  }
  if (suggestion.end.length === 0) {
    return readable(suggestion.start);
  }
  return `${readable(suggestion.start)} – ${readable(suggestion.end)}`;
}

/** Only the last four characters of the key, so it is never shown in full once saved. */
export function maskedKey(key: string): string {
  return key.length <= 4 ? '••••' : `••••${key.substring(key.length - 4)}`;
}

/**
 * Whether a suggestion may be offered for the calendar. The extractor sets `actionable` only
 * when the start is a real local date-time in the future; a date is required as well, so a
 * stray flag can never offer an event the calendar service would refuse.
 */
export function canAddToCalendar(suggestion: Suggestion): boolean {
  return suggestion.actionable === true && suggestion.start.length > 0;
}

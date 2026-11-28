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

// Spaces, line breaks and the invisible joiners keyboards and copy-paste insert.
const KEY_FILLER: RegExp = new RegExp('[\\s\\u200B-\\u200D\\u2060\\uFEFF]', 'g');
const KEY_CHARACTERS: RegExp = new RegExp('^[A-Za-z0-9_-]+$');

/**
 * The API key as it should be stored: spaces, line breaks and invisible characters removed,
 * since they are never part of a key. Returns '' when what is left still holds a character
 * no key contains (for example a letter changed by autocorrect), so it is not saved.
 */
export function cleanApiKey(input: string): string {
  const key: string = input.replace(KEY_FILLER, '');
  return KEY_CHARACTERS.test(key) ? key : '';
}

import { RECOGNITION_SOURCES } from '../model/Recognizer';
import {
  Capture,
  CAPTURE_SOURCES,
  CAPTURE_STATUSES,
  Suggestion,
  SUGGESTION_KINDS
} from '../model/Capture';

/** What was found in the parsed inbox file. */
export interface CaptureReadResult {
  /** The usable records, in file order. */
  captures: Capture[];
  /** How many entries were unusable and left out. */
  dropped: number;
  /** False when the file did not hold a list at all. */
  isList: boolean;
}

/**
 * Turns whatever JSON.parse returned for the inbox file into captures the rest of the app
 * can trust. JSON that parses is not necessarily an inbox: the file may hold null, an
 * object, or an array with broken entries. Usable records are kept and repaired where the
 * repair is safe; the rest are dropped, so one bad entry neither crashes the digest nor
 * costs the whole inbox.
 *
 * No Kit is imported here, so the rules are covered by local unit tests.
 */
export function readCaptures(parsed: Object | null): CaptureReadResult {
  if (!Array.isArray(parsed)) {
    return { captures: [], dropped: 0, isList: false };
  }
  const entries: (Capture | null)[] = parsed as (Capture | null)[];
  const captures: Capture[] = [];
  for (let i = 0; i < entries.length; i++) {
    const entry: Capture | null = entries[i];
    if (entry !== null && isCapture(entry)) {
      captures.push(withUsableSuggestion(withDemoFlag(entry)));
    }
  }
  return { captures: captures, dropped: entries.length - captures.length, isList: true };
}

function isCapture(entry: Capture): boolean {
  if (typeof entry !== 'object' || Array.isArray(entry)) {
    return false;
  }
  return typeof entry.id === 'string' && entry.id.length > 0 &&
    typeof entry.createdAt === 'number' && Number.isFinite(entry.createdAt) &&
    typeof entry.text === 'string' &&
    CAPTURE_SOURCES.includes(entry.source) && CAPTURE_STATUSES.includes(entry.status);
}

/**
 * Only the boolean `true` marks demo data. Any other stored value is read as "real", so a
 * damaged flag can never make a real capture disappear when demo data is removed.
 */
function withDemoFlag(capture: Capture): Capture {
  if (capture.demo !== true) {
    capture.demo = undefined;
  }
  // The same for the simulated-recognition label, and a gallery uri must be text.
  // Where the text came from: only a known source is kept; the older flag reads as 'simulated'.
  if (capture.recognitionSource === undefined && capture.recognitionSimulated === true) {
    capture.recognitionSource = 'simulated';
  }
  if (capture.recognitionSource !== undefined && !RECOGNITION_SOURCES.includes(capture.recognitionSource)) {
    capture.recognitionSource = undefined;
  }
  capture.recognitionSimulated = undefined;
  if (typeof capture.imageUri !== 'string' || capture.imageUri.length === 0) {
    capture.imageUri = undefined;
  }
  return capture;
}

/** A capture whose stored suggestion is unreadable goes back to the queue for the next digest. */
function withUsableSuggestion(capture: Capture): Capture {
  const suggestion: Suggestion | undefined | null = capture.suggestion;
  if (suggestion === undefined) {
    return capture;
  }
  const usable: boolean = suggestion !== null && typeof suggestion === 'object' &&
    typeof suggestion.title === 'string' && typeof suggestion.start === 'string' &&
    typeof suggestion.end === 'string' && typeof suggestion.location === 'string' &&
    typeof suggestion.summary === 'string' && typeof suggestion.kind === 'string' &&
    typeof suggestion.actionable === 'boolean' && typeof suggestion.confidence === 'string';
  if (!usable) {
    capture.suggestion = undefined;
    capture.status = 'new';
    return capture;
  }
  const kept: Suggestion = suggestion as Suggestion;
  // Kinds saved before the contract was narrowed (deadline, place, idea) are not in the union.
  if (!SUGGESTION_KINDS.includes(kept.kind)) {
    kept.kind = 'other';
  }
  // A rarity that is not a score between 0 and 1 with its reason is treated as "not scored".
  const rarity: number | undefined = kept.rarity;
  const reason: string | undefined = kept.rarityReason;
  const scored: boolean = typeof rarity === 'number' && Number.isFinite(rarity) && rarity >= 0 && rarity <= 1 &&
    typeof reason === 'string';
  if (!scored) {
    kept.rarity = undefined;
    kept.rarityReason = undefined;
  }
  return capture;
}

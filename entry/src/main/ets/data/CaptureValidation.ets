import { RECOGNITION_SOURCES, RecognitionSource } from '../model/Recognizer';
import { Capture, CAPTURE_SOURCES, CAPTURE_STATUSES } from '../model/Capture';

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
 * object, or an array with broken entries. Usable records are kept with only the fields the
 * model has; the rest are dropped and counted, so one bad entry costs neither the screen nor
 * the whole inbox. A capture from an older build with a source or status that no longer
 * exists (a note, a call, a digested item) is dropped the same way.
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
      captures.push(cleaned(entry));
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
 * The capture with only the fields of the model. Where the text came from is kept only when
 * it is a known source; the older `recognitionSimulated: true` reads as 'simulated'. A gallery
 * uri and an error must be text. A stored `new` reads as `read`.
 */
function cleaned(entry: Capture): Capture {
  const capture: Capture = {
    id: entry.id,
    createdAt: entry.createdAt,
    source: entry.source,
    text: entry.text,
    // A capture is saved only after its text was read, so a stored 'new' one is finished: older
    // builds kept 'new' to mean "waiting for the night run".
    status: entry.status === 'new' ? 'read' : entry.status
  };
  if (typeof entry.error === 'string' && entry.error.length > 0) {
    capture.error = entry.error;
  }
  if (typeof entry.label === 'string' && entry.label.trim().length > 0) {
    capture.label = entry.label.trim();
  }
  if (typeof entry.imageUri === 'string' && entry.imageUri.length > 0) {
    capture.imageUri = entry.imageUri;
  }
  let source: RecognitionSource | undefined = entry.recognitionSource;
  if (source === undefined && entry.recognitionSimulated === true) {
    source = 'simulated';
  }
  if (source !== undefined && RECOGNITION_SOURCES.includes(source)) {
    capture.recognitionSource = source;
  }
  return capture;
}

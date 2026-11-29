import { RecognitionSource } from './Recognizer';
/**
 * What a capture turned out to be. 'product' covers labels and advertised products;
 * 'call' and 'message' are a missed call to return and an unanswered message to reply to.
 * Anything without a clear kind is 'other'.
 */
export type SuggestionKind = 'event' | 'product' | 'social_post' | 'note' | 'call' | 'message' | 'other';

export const SUGGESTION_KINDS: SuggestionKind[] =
  ['event', 'product', 'social_post', 'note', 'call', 'message', 'other'];

/** What the cloud model understood from one captured text. Empty strings mean "unknown". */
export interface Suggestion {
  kind: SuggestionKind;
  title: string;
  start: string;
  end: string;
  location: string;
  summary: string;
  actionable: boolean;
  confidence: string;
  /** How unusual this is against the user's history, from 0 (usual) to 1 (rare). Absent when not scored. */
  rarity?: number;
  /** One line saying why it stands out. Absent when not scored. */
  rarityReason?: string;
}

export type CaptureStatus = 'new' | 'digested' | 'failed' | 'added' | 'dismissed';

export const CAPTURE_STATUSES: CaptureStatus[] = ['new', 'digested', 'failed', 'added', 'dismissed'];

/** 'call' and 'message' come only from the simulated source; ordinary apps cannot read the real ones. */
export type CaptureSource = 'photo' | 'screenshot' | 'note' | 'call' | 'message';

export const CAPTURE_SOURCES: CaptureSource[] = ['photo', 'screenshot', 'note', 'call', 'message'];

/** One thing the user handed to the phone during the day. */
export interface Capture {
  id: string;
  createdAt: number;
  source: CaptureSource;
  text: string;
  status: CaptureStatus;
  /** True for artificial data (the mock user's history, simulated calls and messages). Absent means real. */
  demo?: boolean;
  suggestion?: Suggestion;
  error?: string;
  eventId?: number;
  /** The gallery asset an automatically read photo or screenshot came from (system build). */
  imageUri?: string;
  /** Where the text of an image came from (T-111); absent for a typed or older capture. */
  recognitionSource?: RecognitionSource;
  /** Older builds' flag, read once as `recognitionSource: 'simulated'` and then dropped. */
  recognitionSimulated?: boolean;
}

/** Local date-time without zone, e.g. 2026-12-12T20:00. */
const LOCAL_DATE_TIME: RegExp = new RegExp('^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}$');

export function isLocalDateTime(value: string): boolean {
  return LOCAL_DATE_TIME.test(value);
}

/**
 * Parses 2026-12-12T20:00 as device-local time. Returns -1 when the value is not a real
 * local date and time.
 */
export function localDateTimeToMillis(value: string): number {
  if (!isLocalDateTime(value)) {
    return -1;
  }
  const year: number = Number.parseInt(value.substring(0, 4));
  const month: number = Number.parseInt(value.substring(5, 7));
  const day: number = Number.parseInt(value.substring(8, 10));
  const hour: number = Number.parseInt(value.substring(11, 13));
  const minute: number = Number.parseInt(value.substring(14, 16));
  if (month < 1 || month > 12 || day < 1 || day > 31 || hour > 23 || minute > 59) {
    return -1;
  }
  // Date silently normalises impossible values (30 February, or a local time skipped by a
  // daylight-saving change), so every component must survive the round trip unchanged.
  const date: Date = new Date(year, month - 1, day, hour, minute);
  if (date.getFullYear() !== year || date.getMonth() !== month - 1 || date.getDate() !== day ||
    date.getHours() !== hour || date.getMinutes() !== minute) {
    return -1;
  }
  return date.getTime();
}

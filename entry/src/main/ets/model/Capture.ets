import { RecognitionSource } from './Recognizer';

/**
 * `new`: just arrived from the gallery; `read`: its text was read and it waits for the night
 * run; `failed`: its text could not be read (`error` says why).
 */
export type CaptureStatus = 'new' | 'read' | 'failed';

export const CAPTURE_STATUSES: CaptureStatus[] = ['new', 'read', 'failed'];

/** A photo or a screenshot that appeared in the gallery. */
export type CaptureSource = 'photo' | 'screenshot';

export const CAPTURE_SOURCES: CaptureSource[] = ['photo', 'screenshot'];

/** One image the person saved during the day, with the text read from it. */
export interface Capture {
  id: string;
  createdAt: number;
  source: CaptureSource;
  text: string;
  status: CaptureStatus;
  error?: string;
  /** A short name the night run gave it ("Grocery receipt"); the list shows it instead of the text. */
  label?: string;
  /** The gallery asset it came from. */
  imageUri?: string;
  /** Where its text came from (T-111). */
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

import { Capture, localDateTimeToMillis } from '../model/Capture';

/** What the Home feed says about a capture: not looked at yet, looked at, or not readable. */
export type CaptureState = 'waiting' | 'understood' | 'failed';

const WEEKDAYS: string[] = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const WEEKDAYS_LONG: string[] = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
const MONTHS: string[] = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const MONTHS_LONG: string[] = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December'];

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

export function captureState(capture: Capture): CaptureState {
  if (capture.status === 'new') {
    return 'waiting';
  }
  return capture.status === 'failed' ? 'failed' : 'understood';
}

/** Local time of day, e.g. 08:05. */
export function clock(millis: number): string {
  const date: Date = new Date(millis);
  return `${twoDigits(date.getHours())}:${twoDigits(date.getMinutes())}`;
}

/** Local day, e.g. Sun 29 Nov. */
export function shortDay(millis: number): string {
  const date: Date = new Date(millis);
  return `${WEEKDAYS[date.getDay()]} ${date.getDate()} ${MONTHS[date.getMonth()]}`;
}

/** Local day and time, e.g. Mon 30 Nov, 14:32. */
export function shortDayTime(millis: number): string {
  return `${shortDay(millis)}, ${clock(millis)}`;
}

/** Local day in full, e.g. Tuesday, 1 December. */
export function longDay(millis: number): string {
  const date: Date = new Date(millis);
  return `${WEEKDAYS_LONG[date.getDay()]}, ${date.getDate()} ${MONTHS_LONG[date.getMonth()]}`;
}

/** Local midnight that starts the day `millis` is in, moved by whole calendar days. */
function dayStart(millis: number, addDays: number): number {
  const date: Date = new Date(millis);
  // Built from calendar fields, so a 23- or 25-hour day does not move the boundary.
  return new Date(date.getFullYear(), date.getMonth(), date.getDate() + addDays).getTime();
}

/** The heading of a day in the feed: Today, Yesterday, or the day itself. */
export function dayLabel(millis: number, now: number): string {
  if (millis >= dayStart(now, 0) && millis < dayStart(now, 1)) {
    return 'Today';
  }
  if (millis >= dayStart(now, -1) && millis < dayStart(now, 0)) {
    return 'Yesterday';
  }
  return shortDay(millis);
}

/** The first line of a capture's text that has something in it; empty when there is none. */
export function firstLine(text: string): string {
  const lines: string[] = text.split('\n');
  for (const line of lines) {
    const trimmed: string = line.trim();
    if (trimmed.length > 0) {
      return trimmed;
    }
  }
  return '';
}

/** One line of the Home feed: a day heading when `capture` is absent, otherwise a capture. */
export interface FeedEntry {
  key: string;
  day: string;
  capture?: Capture;
}

/** The inbox as the Home feed shows it: newest first, with a heading where a new day starts. */
export function feedEntries(captures: Capture[], now: number): FeedEntry[] {
  const newestFirst: Capture[] = captures.slice().sort((a: Capture, b: Capture) => b.createdAt - a.createdAt);
  const entries: FeedEntry[] = [];
  let day: string = '';
  for (const capture of newestFirst) {
    const label: string = dayLabel(capture.createdAt, now);
    if (label !== day) {
      day = label;
      entries.push({ key: `day-${label}`, day: label });
    }
    entries.push({
      key: `${capture.id}|${capture.status}|${capture.demo === true}|${capture.recognitionSimulated === true}`,
      day: label,
      capture: capture
    });
  }
  return entries;
}

/**
 * An item's date for reading: 2026-12-04T20:00 as Fri 4 Dec, 20:00. A value that is not a
 * real local date-time is shown as it is.
 */
export function readableStart(start: string): string {
  const millis: number = localDateTimeToMillis(start);
  if (millis < 0) {
    return start.replace('T', ' ');
  }
  return shortDayTime(millis);
}

import { Capture } from '../model/Capture';
import { CaptureReadResult, readCaptures } from './CaptureValidation';

/**
 * Decides what to do with a stored list file (the inbox, the items) when the app starts, so
 * that a file the app cannot read is never overwritten by the next save.
 *
 * Before this, "there is no inbox yet" and "there is an inbox but it cannot be read" both
 * came back as an empty list, and the next save replaced the unreadable file with whatever
 * was captured next. Now an unreadable file is renamed aside first.
 *
 * No Kit is imported here. The file operations come in through `InboxFiles`, so the whole
 * decision, including a rename that fails, is covered by local unit tests.
 */

/** The three file operations the decision needs. The stores implement them with File Kit. */
export interface InboxFiles {
  exists(path: string): boolean;
  readText(path: string): string;
  rename(from: string, to: string): void;
}

export type InboxState = 'missing' | 'empty' | 'read' | 'setAside' | 'stuck';

/** What parsed JSON held, as a reader of one kind of record sees it. */
export interface ListRead<T> {
  /** The usable records, in file order. */
  entries: T[];
  /** How many entries were unusable and left out. */
  dropped: number;
  /** False when the JSON was not a list at all. */
  isList: boolean;
}

/** What the text of a list file holds. */
export interface ListText<T> {
  /** True when the text is not such a list and its file has to be kept out of harm's way. */
  corrupt: boolean;
  problem: string;
  entries: T[];
  dropped: number;
}

/** What loading a list file came to. */
export interface ListLoad<T> {
  /**
   * `missing` and `empty`: nothing saved yet. `read`: the records were read. `setAside`: the
   * file could not be read and was renamed to `setAsideTo`. `stuck`: it could not be read
   * and could not be renamed either, so saving must be refused.
   */
  state: InboxState;
  /** The usable records; empty unless the state is `read`. */
  entries: T[];
  /** Entries of a readable file that were unusable and left out. */
  dropped: number;
  /** Where the unreadable file went, or an empty string. */
  setAsideTo: string;
  /** Why the file counts as unreadable, for the log; empty when it was read. */
  problem: string;
}

/** What loading the inbox came to; `captures` are the records. */
export interface InboxLoad {
  state: InboxState;
  captures: Capture[];
  dropped: number;
  setAsideTo: string;
  problem: string;
}

/** What the text of an inbox file holds; `captures` are the records. */
export interface InboxText {
  corrupt: boolean;
  problem: string;
  captures: Capture[];
  dropped: number;
}

/**
 * Reads the text of a list file with `read`, which turns parsed JSON into records. The text
 * is corrupt when it is not JSON, when the JSON is not a list, or when the list has entries
 * and not one of them is usable (`noun` names them in the problem): in each case nothing was
 * read, and the file may be the only copy of what the user saved.
 *
 * Text that is empty or only white space is a list with nothing in it, not a corrupt one.
 * A list with some unusable entries is read: the usable ones are kept.
 */
export function readListText<T>(text: string, read: (parsed: Object | null) => ListRead<T>, noun: string): ListText<T> {
  if (text.trim().length === 0) {
    return { corrupt: false, problem: '', entries: [], dropped: 0 };
  }
  let parsed: Object | null;
  try {
    parsed = JSON.parse(text) as Object | null;
  } catch (e) {
    return { corrupt: true, problem: 'the file is not valid JSON', entries: [], dropped: 0 };
  }
  const result: ListRead<T> = read(parsed);
  if (!result.isList) {
    return { corrupt: true, problem: 'the file does not hold a list', entries: [], dropped: 0 };
  }
  if (result.entries.length === 0 && result.dropped > 0) {
    return {
      corrupt: true,
      problem: `none of the ${result.dropped} entries in the file is ${noun}`,
      entries: [],
      dropped: result.dropped
    };
  }
  return { corrupt: false, problem: '', entries: result.entries, dropped: result.dropped };
}

function readCaptureList(parsed: Object | null): ListRead<Capture> {
  const result: CaptureReadResult = readCaptures(parsed);
  return { entries: result.captures, dropped: result.dropped, isList: result.isList };
}

/** Reads the text of an inbox file; see `readListText`. */
export function readInboxText(text: string): InboxText {
  const read: ListText<Capture> = readListText<Capture>(text, readCaptureList, 'a capture');
  return { corrupt: read.corrupt, problem: read.problem, captures: read.entries, dropped: read.dropped };
}

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

/** A UTC time as 20261128T221502Z: sortable, the same on every device, and safe in a file name. */
export function fileTimestamp(millis: number): string {
  const date: Date = new Date(millis);
  return `${date.getUTCFullYear()}${twoDigits(date.getUTCMonth() + 1)}${twoDigits(date.getUTCDate())}T` +
    `${twoDigits(date.getUTCHours())}${twoDigits(date.getUTCMinutes())}${twoDigits(date.getUTCSeconds())}Z`;
}

/** How many differently numbered names are tried before giving up on a free one. */
const MAX_NAME_ATTEMPTS: number = 100;

/**
 * The name an unreadable file is renamed to: `<path>.corrupt-<time>`, with `-2`, `-3`… added
 * when that name is taken, so an earlier set-aside file is never replaced either. Returns an
 * empty string when no free name is found.
 */
export function setAsidePath(files: InboxFiles, path: string, now: number): string {
  const base: string = `${path}.corrupt-${fileTimestamp(now)}`;
  for (let attempt = 1; attempt <= MAX_NAME_ATTEMPTS; attempt++) {
    const candidate: string = attempt === 1 ? base : `${base}-${attempt}`;
    if (!files.exists(candidate)) {
      return candidate;
    }
  }
  return '';
}

function setAside<T>(files: InboxFiles, path: string, now: number, problem: string): ListLoad<T> {
  try {
    const target: string = setAsidePath(files, path, now);
    if (target.length > 0) {
      files.rename(path, target);
      return { state: 'setAside', entries: [], dropped: 0, setAsideTo: target, problem: problem };
    }
  } catch (e) {
    // Falls through: the unreadable file is still in place.
  }
  return { state: 'stuck', entries: [], dropped: 0, setAsideTo: '', problem: problem };
}

/**
 * Loads the list file at `path`, reading its text with `readText`. Never throws. `now`
 * (epoch milliseconds) only names a file that is set aside.
 */
export function loadListFile<T>(files: InboxFiles, path: string, now: number,
  readText: (text: string) => ListText<T>): ListLoad<T> {
  let present: boolean;
  try {
    present = files.exists(path);
  } catch (e) {
    // Not knowing whether a file is there is treated like a file that cannot be read.
    return setAside<T>(files, path, now, 'the file could not be checked');
  }
  if (!present) {
    return { state: 'missing', entries: [], dropped: 0, setAsideTo: '', problem: '' };
  }
  let text: string;
  try {
    text = files.readText(path);
  } catch (e) {
    return setAside<T>(files, path, now, 'the file could not be read');
  }
  const list: ListText<T> = readText(text);
  if (list.corrupt) {
    return setAside<T>(files, path, now, list.problem);
  }
  if (list.entries.length === 0 && list.dropped === 0) {
    return { state: 'empty', entries: [], dropped: 0, setAsideTo: '', problem: '' };
  }
  return { state: 'read', entries: list.entries, dropped: list.dropped, setAsideTo: '', problem: '' };
}

/** Loads the inbox at `path`; see `loadListFile`. */
export function loadInbox(files: InboxFiles, path: string, now: number): InboxLoad {
  const loaded: ListLoad<Capture> = loadListFile<Capture>(files, path, now,
    (text: string) => readListText<Capture>(text, readCaptureList, 'a capture'));
  return {
    state: loaded.state,
    captures: loaded.entries,
    dropped: loaded.dropped,
    setAsideTo: loaded.setAsideTo,
    problem: loaded.problem
  };
}

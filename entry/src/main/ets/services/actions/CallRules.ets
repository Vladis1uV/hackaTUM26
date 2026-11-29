import { CallerStats, CallRecord } from '../../model/Calls';

/**
 * The call-log rules of T-601 without Kit imports, so they are unit-tested: reading a row,
 * the per-caller stats, and the demo month of calls.
 */

/** The value of the `extra1` column on every row Demo setup writes; removing deletes only these. */
export const DEMO_CALL_MARKER: string = 'sleepingphone-demo';

/** A call-log row as plain values, the way the system file hands it over. */
export interface CallRow {
  id: string;
  phoneNumber: string;
  displayName: string;
  /** As stored: seconds or milliseconds since 1970. */
  beginTime: number;
  answerState: number;
  callDirection: number;
  talkDuration: number;
  extra1: string;
}

/** A row to write: the columns the system call log takes. */
export interface CallInsert {
  phoneNumber: string;
  displayName: string;
  beginTime: number;
  endTime: number;
  answerState: number;
  callDirection: number;
  ringDuration: number;
  talkDuration: number;
  extra1: string;
}

/** Numbers are compared without spaces, dashes, dots and brackets. */
export function normalizedNumber(phone: string): string {
  return phone.replace(new RegExp('[\\s\\-().]', 'g'), '');
}

/** Milliseconds from a stored time that may be in seconds (the system's own rows) or milliseconds. */
export function millisOf(stored: number): number {
  return stored > 0 && stored < 100000000000 ? stored * 1000 : stored;
}

/**
 * A row as a `CallRecord`: `answer_state` 0 missed, 1 answered, 2 rejected; `call_direction`
 * 0 in, 1 out. Any other value gives undefined, so the row is skipped and counted by the caller.
 */
export function recordOf(row: CallRow): CallRecord | undefined {
  const states: ('missed' | 'answered' | 'rejected')[] = ['missed', 'answered', 'rejected'];
  if (!Number.isInteger(row.answerState) || row.answerState < 0 || row.answerState > 2) {
    return undefined;
  }
  if (row.callDirection !== 0 && row.callDirection !== 1) {
    return undefined;
  }
  return {
    id: row.id,
    number: row.phoneNumber,
    name: row.displayName,
    time: millisOf(row.beginTime),
    state: states[row.answerState],
    direction: row.callDirection === 0 ? 'in' : 'out',
    talkSeconds: Number.isFinite(row.talkDuration) ? Math.max(0, row.talkDuration) : 0,
    demo: row.extra1 === DEMO_CALL_MARKER
  };
}

/** The records of the last `days` days before `now`, newest first. */
export function recentRecords(records: CallRecord[], now: number, days: number): CallRecord[] {
  const since: number = now - days * 24 * 60 * 60 * 1000;
  return records.filter((r: CallRecord) => r.time >= since && r.time <= now)
    .sort((a: CallRecord, b: CallRecord) => b.time - a.time);
}

/** Per number (normalized): how many calls, how they ended, the latest one; most calls first. */
export function stats(records: CallRecord[]): CallerStats[] {
  const byNumber: Map<string, CallerStats> = new Map<string, CallerStats>();
  for (const record of records) {
    const key: string = normalizedNumber(record.number);
    let caller: CallerStats | undefined = byNumber.get(key);
    if (caller === undefined) {
      caller = { number: key, name: record.name, calls: 0, answered: 0, missed: 0, rejected: 0, lastCall: 0 };
      byNumber.set(key, caller);
    }
    caller.calls++;
    if (record.state === 'answered') {
      caller.answered++;
    } else if (record.state === 'missed') {
      caller.missed++;
    } else {
      caller.rejected++;
    }
    if (record.time > caller.lastCall) {
      caller.lastCall = record.time;
      if (record.name.length > 0) {
        caller.name = record.name;
      }
    } else if (caller.name.length === 0) {
      caller.name = record.name;
    }
  }
  return Array.from(byNumber.values()).sort((a: CallerStats, b: CallerStats) => b.calls - a.calls);
}

const HOUR_MS: number = 60 * 60 * 1000;
const DAY_MS: number = 24 * HOUR_MS;

/** Invented numbers in a range that is not assigned to anyone. */
export const DEMO_MOM: string = '+49 151 00000101';
export const DEMO_COLLEAGUE: string = '+49 151 00000102';
export const DEMO_UNKNOWN: string = '+49 30 00000199';
export const DEMO_BROTHER: string = '+49 151 00000103';
export const DEMO_BROTHER_NAME: string = 'Brother';
export const DEMO_DAD: string = '+49 151 00000104';
export const DEMO_FRIEND: string = '+49 151 00000105';
export const DEMO_DENTIST: string = '+49 89 00000120';

/** `midnight` is the start of today; the hour is a plain offset, a daylight-saving shift does not matter here. */
function call(midnight: number, daysAgo: number, hour: number, phone: string, name: string, answerState: number,
  direction: number, talkSeconds: number): CallInsert {
  const begin: number = midnight - daysAgo * DAY_MS + hour * HOUR_MS;
  return {
    phoneNumber: phone,
    displayName: name,
    beginTime: begin,
    endTime: begin + Math.max(talkSeconds, 20) * 1000,
    answerState: answerState,
    callDirection: direction,
    ringDuration: 20,
    talkDuration: talkSeconds,
    extra1: DEMO_CALL_MARKER
  };
}

/**
 * The demo month of calls: Mom every two or three days, answered every time but once; the team
 * lead Lena most work days; the brother, Dad and a friend, always answered; the dentist's practice
 * and an unknown number once. Today (before `now`): Lena and Mom answered, a rejected unknown call. Mom and Lena agree with
 * the demo month of texts (T-602). The brother calls every few days and is always answered, so
 * a missed call from him (`missedCallNow`) stands out. All rows carry DEMO_CALL_MARKER.
 */
export function demoCalls(now: number): CallInsert[] {
  const today: Date = new Date(now);
  today.setHours(0, 0, 0, 0);
  const midnight: number = today.getTime();
  const rows: CallInsert[] = [];
  const momDays: number[] = [2, 4, 7, 9, 11, 14, 16, 18, 21, 23, 26, 28];
  for (const day of momDays) {
    // One missed call from Mom in the month, returned the same evening.
    rows.push(call(midnight, day, 19, DEMO_MOM, 'Mom', day === 16 ? 0 : 1, 0, day === 16 ? 0 : 600));
    if (day === 16) {
      rows.push(call(midnight, day, 21, DEMO_MOM, 'Mom', 1, 1, 420));
    }
  }
  // The team lead Lena: most work days, nearly always answered.
  for (const day of [1, 2, 3, 5, 8, 9, 10, 13, 15, 16, 17, 20, 22, 23, 24, 27]) {
    rows.push(call(midnight, day, 10, DEMO_COLLEAGUE, 'Lena Brandt', day === 13 ? 0 : 1, 0, day === 13 ? 0 : 300));
  }
  for (const day of [4, 11, 18, 25]) {
    rows.push(call(midnight, day, 15, DEMO_COLLEAGUE, 'Lena Brandt', 1, 1, 240));
  }
  // The brother calls every few days in the evening and is always answered.
  for (const day of [1, 4, 6, 10, 13, 15, 19, 24, 27]) {
    rows.push(call(midnight, day, 20, DEMO_BROTHER, DEMO_BROTHER_NAME, 1, 0, 900));
  }
  // Dad on Sunday evenings, and the person calls back during the week.
  for (const day of [3, 10, 17, 24]) {
    rows.push(call(midnight, day, 18, DEMO_DAD, 'Dad', 1, 0, 1200));
  }
  for (const day of [7, 21]) {
    rows.push(call(midnight, day, 19, DEMO_DAD, 'Dad', 1, 1, 600));
  }
  // A friend now and then.
  for (const day of [2, 6, 9, 14, 20, 25]) {
    rows.push(call(midnight, day, 21, DEMO_FRIEND, 'Jonas', 1, 0, 480));
  }
  // The dentist's practice once, and an unknown number once.
  rows.push(call(midnight, 11, 9, DEMO_DENTIST, 'Dental practice', 1, 0, 120));
  rows.push(call(midnight, 12, 15, DEMO_UNKNOWN, '', 0, 0, 0));
  // Today, all ordinary: Lena and Mom answered, and a rejected call from an unknown number. The
  // unusual call of the demo is added on demand: "Missed call from Brother now".
  const todayCalls: CallInsert[] = [
    call(midnight, 0, 0, DEMO_COLLEAGUE, 'Lena Brandt', 1, 0, 360),
    call(midnight, 0, 0, DEMO_MOM, 'Mom', 1, 0, 540),
    call(midnight, 0, 0, '+49 89 00000177', '', 2, 0, 0)
  ];
  const hoursAgo: number[] = [5, 3, 2];
  for (let i = 0; i < todayCalls.length; i++) {
    todayCalls[i].beginTime = now - hoursAgo[i] * HOUR_MS;
    todayCalls[i].endTime = todayCalls[i].beginTime + Math.max(todayCalls[i].talkDuration, 5) * 1000;
    rows.push(todayCalls[i]);
  }
  return rows;
}

/** One missed call from the brother, a minute before `now`: the demo of an unusual call. */
export function missedCallNow(now: number): CallInsert {
  return {
    phoneNumber: DEMO_BROTHER,
    displayName: DEMO_BROTHER_NAME,
    beginTime: now - 60 * 1000,
    endTime: now - 40 * 1000,
    answerState: 0,
    callDirection: 0,
    ringDuration: 20,
    talkDuration: 0,
    extra1: DEMO_CALL_MARKER
  };
}

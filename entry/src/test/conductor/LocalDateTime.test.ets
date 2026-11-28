import { describe, expect, it } from '@ohos/hypium';
import { isLocalDateTime, localDateTimeToMillis } from '../../main/ets/model/Capture';

const MINUTE_MS: number = 60 * 1000;
const HOUR_MS: number = 60 * MINUTE_MS;

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

function format(year: number, month: number, day: number, hour: number, minute: number): string {
  return `${year}-${twoDigits(month)}-${twoDigits(day)}T${twoDigits(hour)}:${twoDigits(minute)}`;
}

/**
 * Moves a wall-clock time by whole minutes without asking the time zone anything, so the
 * result may be a time that does not exist locally. The fields are carried through UTC,
 * which has no gaps, and that handles the roll-over into another day, month or year.
 */
function shiftWallClock(year: number, month: number, day: number, hour: number, minute: number,
  deltaMinutes: number): string {
  const shifted: Date = new Date(Date.UTC(year, month - 1, day, hour, minute) + deltaMinutes * MINUTE_MS);
  return format(shifted.getUTCFullYear(), shifted.getUTCMonth() + 1, shifted.getUTCDate(), shifted.getUTCHours(),
    shifted.getUTCMinutes());
}

/**
 * Finds a local wall-clock time that does not exist in the given year because the clocks
 * of the zone the tests run in were moved forward. Returns an empty string when the zone
 * has no such change, so the test does not depend on the machine's time zone.
 */
function findSkippedLocalTime(year: number): string {
  let previous: Date = new Date(year, 0, 1, 0, 0);
  for (let hour = 1; hour <= 366 * 24; hour++) {
    const current: Date = new Date(previous.getTime() + HOUR_MS);
    // getTimezoneOffset() is UTC minus local, so it drops when the clocks jump forward.
    if (current.getTimezoneOffset() < previous.getTimezoneOffset()) {
      // The jump is somewhere inside this hour; walk it minute by minute to find the first
      // instant after it. The minute before that instant on the wall clock is inside the gap.
      let afterJump: Date = current;
      for (let minute = 1; minute <= 60; minute++) {
        const candidate: Date = new Date(previous.getTime() + minute * MINUTE_MS);
        if (candidate.getTimezoneOffset() < previous.getTimezoneOffset()) {
          afterJump = candidate;
          break;
        }
      }
      return shiftWallClock(afterJump.getFullYear(), afterJump.getMonth() + 1, afterJump.getDate(),
        afterJump.getHours(), afterJump.getMinutes(), -1);
    }
    previous = current;
  }
  return '';
}

export default function localDateTimeTest() {
  describe('localDateTimeToMillis', () => {
    it('reads a valid local date and time', 0, () => {
      const expected: number = new Date(2026, 11, 12, 20, 0).getTime();
      expect(localDateTimeToMillis('2026-12-12T20:00')).assertEqual(expected);
    });

    it('accepts 29 February only in a leap year', 0, () => {
      expect(localDateTimeToMillis('2028-02-29T09:15')).assertEqual(new Date(2028, 1, 29, 9, 15).getTime());
      expect(localDateTimeToMillis('2026-02-29T09:15')).assertEqual(-1);
    });

    it('rejects an impossible date instead of moving it to the next month', 0, () => {
      expect(localDateTimeToMillis('2026-02-30T10:00')).assertEqual(-1);
      expect(localDateTimeToMillis('2026-04-31T10:00')).assertEqual(-1);
      expect(localDateTimeToMillis('2026-13-01T10:00')).assertEqual(-1);
      expect(localDateTimeToMillis('2026-00-10T10:00')).assertEqual(-1);
      expect(localDateTimeToMillis('2026-05-00T10:00')).assertEqual(-1);
    });

    it('rejects an impossible time of day', 0, () => {
      expect(localDateTimeToMillis('2026-12-12T24:00')).assertEqual(-1);
      expect(localDateTimeToMillis('2026-12-12T20:60')).assertEqual(-1);
    });

    it('rejects a value in another format', 0, () => {
      expect(localDateTimeToMillis('')).assertEqual(-1);
      expect(localDateTimeToMillis('2026-12-12')).assertEqual(-1);
      expect(localDateTimeToMillis('2026-12-12 20:00')).assertEqual(-1);
      expect(localDateTimeToMillis('2026-12-12T20:00:00')).assertEqual(-1);
      expect(localDateTimeToMillis('2026-12-12T20:00Z')).assertEqual(-1);
      expect(isLocalDateTime('2026-12-12T20:00')).assertTrue();
      expect(isLocalDateTime('12.12.2026 20:00')).assertFalse();
    });

    it('rejects a local time skipped by a daylight-saving change', 0, () => {
      const skipped: string = findSkippedLocalTime(2026);
      if (skipped.length === 0) {
        // The zone of this machine never moves its clocks forward, so there is no skipped
        // time to reject. The same wall-clock time must then be accepted.
        console.info('localDateTimeToMillis: no daylight-saving gap in this time zone, checking the plain case');
        expect(localDateTimeToMillis('2026-03-29T02:30')).assertEqual(new Date(2026, 2, 29, 2, 30).getTime());
        return;
      }
      console.info(`localDateTimeToMillis: skipped local time in this zone is ${skipped}`);
      expect(localDateTimeToMillis(skipped)).assertEqual(-1);
    });

    it('finds a gap that ends at midnight on the day before', 0, () => {
      // Pure wall-clock arithmetic, the same in every zone: the minute before 00:00 belongs
      // to the previous day, month and year.
      expect(shiftWallClock(2026, 3, 29, 0, 0, -1)).assertEqual('2026-03-28T23:59');
      expect(shiftWallClock(2026, 3, 1, 0, 0, -1)).assertEqual('2026-02-28T23:59');
      expect(shiftWallClock(2026, 1, 1, 0, 0, -1)).assertEqual('2025-12-31T23:59');
      expect(shiftWallClock(2026, 3, 28, 23, 59, 1)).assertEqual('2026-03-29T00:00');
    });

    it('accepts the first minute after a daylight-saving gap', 0, () => {
      const skipped: string = findSkippedLocalTime(2026);
      if (skipped.length === 0) {
        return;
      }
      // The gap ends one minute after the skipped time found above, possibly on the next day.
      const afterGap: string = shiftWallClock(Number.parseInt(skipped.substring(0, 4)),
        Number.parseInt(skipped.substring(5, 7)), Number.parseInt(skipped.substring(8, 10)),
        Number.parseInt(skipped.substring(11, 13)), Number.parseInt(skipped.substring(14, 16)), 1);
      expect(localDateTimeToMillis(afterGap) > 0).assertTrue();
    });
  });
}

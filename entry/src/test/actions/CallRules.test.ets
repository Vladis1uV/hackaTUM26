import { describe, expect, it } from '@ohos/hypium';
import { CallerStats, CallRecord } from '../../main/ets/model/Calls';
import {
  CallInsert, CallRow, DEMO_BROTHER, DEMO_CALL_MARKER, DEMO_COLLEAGUE, DEMO_MOM, demoCalls, millisOf, missedCallNow,
  normalizedNumber, recentRecords, recordOf, stats
} from '../../main/ets/services/actions/CallRules';

const NOW: number = new Date(2026, 10, 29, 22, 0).getTime();
const DAY_MS: number = 24 * 60 * 60 * 1000;

function row(id: string, answerState: number, callDirection: number, extra1: string = ''): CallRow {
  return {
    id: id, phoneNumber: '+49 151 000-00101', displayName: 'Mom', beginTime: NOW - DAY_MS, answerState: answerState,
    callDirection: callDirection, talkDuration: 60, extra1: extra1
  };
}

function record(number: string, state: 'missed' | 'rejected' | 'answered', daysAgo: number, name: string = ''): CallRecord {
  return {
    id: `${number}-${daysAgo}`, number: number, name: name, time: NOW - daysAgo * DAY_MS, state: state, direction: 'in',
    talkSeconds: 0, demo: false
  };
}

function recordsOf(inserts: CallInsert[]): CallRecord[] {
  return inserts.map((insert: CallInsert, i: number): CallRow => {
    return {
      id: `${i}`, phoneNumber: insert.phoneNumber, displayName: insert.displayName, beginTime: insert.beginTime,
      answerState: insert.answerState, callDirection: insert.callDirection, talkDuration: insert.talkDuration,
      extra1: insert.extra1
    };
  }).map((r: CallRow) => recordOf(r) as CallRecord);
}

export default function callRulesTest() {
  describe('the call log rows', () => {
    it('maps answer_state and call_direction', 0, () => {
      expect((recordOf(row('a', 0, 0)) as CallRecord).state).assertEqual('missed');
      expect((recordOf(row('b', 1, 0)) as CallRecord).state).assertEqual('answered');
      expect((recordOf(row('c', 2, 1)) as CallRecord).state).assertEqual('rejected');
      expect((recordOf(row('c', 2, 1)) as CallRecord).direction).assertEqual('out');
    });

    it('skips a row with an unknown state or direction', 0, () => {
      expect(recordOf(row('x', 3, 0))).assertUndefined();
      expect(recordOf(row('y', -1, 0))).assertUndefined();
      expect(recordOf(row('z', 1, 2))).assertUndefined();
    });

    it('marks demo rows by the marker only', 0, () => {
      expect((recordOf(row('d', 1, 0, DEMO_CALL_MARKER)) as CallRecord).demo).assertTrue();
      expect((recordOf(row('r', 1, 0, 'something')) as CallRecord).demo).assertFalse();
    });

    it('reads a time in seconds or in milliseconds', 0, () => {
      expect(millisOf(1796000000)).assertEqual(1796000000000);
      expect(millisOf(1796000000000)).assertEqual(1796000000000);
    });

    it('keeps the last days, newest first', 0, () => {
      const kept: CallRecord[] = recentRecords([record('1', 'answered', 31), record('2', 'answered', 1),
        record('3', 'missed', 0.5)], NOW, 30);
      expect(kept.map((r: CallRecord) => r.number).join()).assertEqual('3,2');
    });
  });

  describe('stats', () => {
    it('counts per number, comparing numbers without spaces and dashes', 0, () => {
      expect(normalizedNumber('+49 (151) 000-00.101')).assertEqual('+4915100000101');
      const callers: CallerStats[] = stats([record('+49 151 000 00101', 'answered', 3, 'Mom'),
        record('+49151-00000101', 'missed', 1, 'Mom'), record('+49 30 1', 'rejected', 2)]);
      expect(callers.length).assertEqual(2);
      expect(callers[0].calls).assertEqual(2);
      expect(callers[0].answered).assertEqual(1);
      expect(callers[0].missed).assertEqual(1);
      expect(callers[0].lastCall).assertEqual(NOW - DAY_MS);
      expect(callers[1].rejected).assertEqual(1);
    });
  });

  describe('the demo month of calls', () => {
    const startOfToday: number = new Date(NOW).setHours(0, 0, 0, 0);

    it('marks the demo rows and seeds today with answered calls from Mom and Lena and a rejected unknown call', 0, () => {
      const inserts: CallInsert[] = demoCalls(NOW);
      expect(inserts.every((i: CallInsert) => i.extra1 === DEMO_CALL_MARKER)).assertTrue();
      const today: CallRecord[] = recentRecords(recordsOf(inserts), NOW, 30)
        .filter((r: CallRecord) => r.time >= startOfToday && r.direction === 'in');
      expect(today.some((r: CallRecord) => r.number === DEMO_MOM && r.state === 'answered')).assertTrue();
      expect(today.some((r: CallRecord) => r.number === DEMO_COLLEAGUE && r.state === 'answered')).assertTrue();
      expect(today.some((r: CallRecord) => r.name === '' && r.state === 'rejected')).assertTrue();
      expect(today.some((r: CallRecord) => r.number === DEMO_BROTHER && r.state === 'missed')).assertFalse();
    });

    it('gives Mom and Lena a history of regularly answered incoming calls', 0, () => {
      const month: CallRecord[] = recordsOf(demoCalls(NOW))
        .filter((r: CallRecord) => r.time < startOfToday && r.direction === 'in');
      const callers: CallerStats[] = stats(month);
      const mom: CallerStats = callers.find((c: CallerStats) => c.number === normalizedNumber(DEMO_MOM)) as CallerStats;
      const lena: CallerStats = callers.find((c: CallerStats) => c.number === normalizedNumber(DEMO_COLLEAGUE)) as CallerStats;
      expect(mom.calls >= 10).assertTrue();
      expect(mom.answered / mom.calls >= 0.9).assertTrue();
      expect(lena.name).assertEqual('Lena Brandt');
      expect(lena.calls >= 10).assertTrue();
      expect(lena.answered / lena.calls >= 0.9).assertTrue();
    });

    it('creates a missed call on demand from the brother whose earlier calls were answered', 0, () => {
      const earlier: CallRecord[] = recordsOf(demoCalls(NOW)).filter((r: CallRecord) =>
        r.number === DEMO_BROTHER && r.direction === 'in' && r.time < startOfToday);
      expect(earlier.length > 1).assertTrue();
      expect(earlier.every((r: CallRecord) => r.state === 'answered')).assertTrue();

      const missed: CallRecord = recordsOf([missedCallNow(NOW)])[0];
      expect(missed.number).assertEqual(DEMO_BROTHER);
      expect(missed.direction).assertEqual('in');
      expect(missed.state).assertEqual('missed');
      expect(missed.demo).assertTrue();
      expect(missed.time >= startOfToday && missed.time <= NOW).assertTrue();
    });
  });
}

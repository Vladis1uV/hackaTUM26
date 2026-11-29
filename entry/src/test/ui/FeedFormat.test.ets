import { describe, expect, it } from '@ohos/hypium';
import { Capture, CaptureSource, CaptureStatus } from '../../main/ets/model/Capture';
import {
  captureState,
  clock,
  dayLabel,
  FeedEntry,
  feedEntries,
  firstLine,
  longDay,
  readableStart,
  shortDay,
  shortDayTime
} from '../../main/ets/components/FeedFormat';

function at(year: number, month: number, day: number, hour: number, minute: number): number {
  return new Date(year, month - 1, day, hour, minute).getTime();
}

function capture(id: string, createdAt: number, status: CaptureStatus, source: CaptureSource): Capture {
  return { id: id, createdAt: createdAt, source: source, text: id, status: status };
}

export default function feedFormatTest() {
  describe('captureState', () => {
    it('a new capture waits for the night', 0, () => {
      expect(captureState(capture('a', 0, 'new', 'note'))).assertEqual('waiting');
    });

    it('a failed capture could not be read', 0, () => {
      expect(captureState(capture('a', 0, 'failed', 'photo'))).assertEqual('failed');
    });

    it('a digested, added or dismissed capture is understood', 0, () => {
      expect(captureState(capture('a', 0, 'digested', 'note'))).assertEqual('understood');
      expect(captureState(capture('a', 0, 'added', 'note'))).assertEqual('understood');
      expect(captureState(capture('a', 0, 'dismissed', 'note'))).assertEqual('understood');
    });
  });

  describe('dates for reading', () => {
    it('writes the time of day with two digits', 0, () => {
      expect(clock(at(2026, 11, 30, 8, 5))).assertEqual('08:05');
      expect(clock(at(2026, 11, 30, 18, 10))).assertEqual('18:10');
    });

    it('writes a day short and in full', 0, () => {
      expect(shortDay(at(2026, 11, 29, 12, 2))).assertEqual('Sun 29 Nov');
      expect(shortDayTime(at(2026, 11, 30, 14, 32))).assertEqual('Mon 30 Nov, 14:32');
      expect(longDay(at(2026, 12, 1, 7, 0))).assertEqual('Tuesday, 1 December');
    });

    it('writes an item date as a day and a time', 0, () => {
      expect(readableStart('2026-12-04T20:00')).assertEqual('Fri 4 Dec, 20:00');
    });

    it('shows a value that is not a real date as it is', 0, () => {
      expect(readableStart('2026-02-30T10:00')).assertEqual('2026-02-30 10:00');
      expect(readableStart('soon')).assertEqual('soon');
    });
  });

  describe('dayLabel', () => {
    const now: number = at(2026, 12, 1, 9, 0);

    it('names today and yesterday', 0, () => {
      expect(dayLabel(at(2026, 12, 1, 0, 0), now)).assertEqual('Today');
      expect(dayLabel(at(2026, 12, 1, 23, 59), now)).assertEqual('Today');
      expect(dayLabel(at(2026, 11, 30, 23, 59), now)).assertEqual('Yesterday');
      expect(dayLabel(at(2026, 11, 30, 0, 0), now)).assertEqual('Yesterday');
    });

    it('writes any other day out, also a later one', 0, () => {
      expect(dayLabel(at(2026, 11, 29, 23, 59), now)).assertEqual('Sun 29 Nov');
      expect(dayLabel(at(2026, 12, 2, 0, 0), now)).assertEqual('Wed 2 Dec');
    });
  });

  describe('firstLine', () => {
    it('takes the first line that has something in it', 0, () => {
      expect(firstLine('\n  \n  Tame Impala  \nOlympiahalle')).assertEqual('Tame Impala');
    });

    it('is empty for a text with nothing in it', 0, () => {
      expect(firstLine('')).assertEqual('');
      expect(firstLine(' \n ')).assertEqual('');
    });
  });

  describe('feedEntries', () => {
    const now: number = at(2026, 12, 1, 9, 0);

    it('is empty for an empty inbox', 0, () => {
      expect(feedEntries([], now).length).assertEqual(0);
    });

    it('puts the newest first with one heading per day', 0, () => {
      const stored: Capture[] = [
        capture('old', at(2026, 11, 29, 12, 2), 'digested', 'note'),
        capture('yesterday', at(2026, 11, 30, 14, 32), 'digested', 'screenshot'),
        capture('early', at(2026, 12, 1, 7, 48), 'new', 'photo'),
        capture('late', at(2026, 12, 1, 8, 5), 'new', 'note')
      ];
      const entries: FeedEntry[] = feedEntries(stored, now);
      const shown: string[] = entries.map((e: FeedEntry) => e.capture === undefined ? `[${e.day}]` : e.capture.id);
      expect(shown.join(' ')).assertEqual('[Today] late early [Yesterday] yesterday [Sun 29 Nov] old');
    });

    it('leaves the stored order as it was', 0, () => {
      const stored: Capture[] = [
        capture('a', at(2026, 12, 1, 7, 0), 'new', 'note'),
        capture('b', at(2026, 12, 1, 8, 0), 'new', 'note')
      ];
      feedEntries(stored, now);
      expect(stored[0].id).assertEqual('a');
    });

    it('gives a capture a new key when its state changes, so its row is redrawn', 0, () => {
      const before: FeedEntry[] = feedEntries([capture('a', at(2026, 12, 1, 7, 0), 'new', 'note')], now);
      const after: FeedEntry[] = feedEntries([capture('a', at(2026, 12, 1, 7, 0), 'digested', 'note')], now);
      expect(before[1].key === after[1].key).assertFalse();
    });
  });
}

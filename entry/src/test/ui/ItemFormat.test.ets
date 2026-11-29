import { describe, expect, it } from '@ohos/hypium';
import { Capture } from '../../main/ets/model/Capture';
import { Item } from '../../main/ets/model/Item';
import {
  captureOutcome, copyItems, itemAsSuggestion, itemsOfCapture, itemSource, itemWhen, planCount
} from '../../main/ets/components/ItemFormat';

function item(captureId: string, start: string): Item {
  return {
    id: 'i1', captureId: captureId, type: 'plan', group: 'concerts', title: 'Concert', detail: 'Old Tram Depot',
    start: start, importance: 0.7, adjust: 0, runDay: '2026-11-28', shown: false, snoozed: false, status: 'open'
  };
}

export default function itemFormatTest() {
  describe('itemWhen', () => {
    it('shows a date and time readably, and nothing without a date', 0, () => {
      expect(itemWhen('2026-12-11T20:00')).assertEqual('2026-12-11 20:00');
      expect(itemWhen('')).assertEqual('');
    });
  });

  describe('itemSource', () => {
    const captures: Capture[] = [{ id: 'c1', createdAt: 0, source: 'screenshot', text: 'x', status: 'digested' }];

    it('finds the source of the capture the item came from', 0, () => {
      expect(itemSource(item('c1', ''), captures)).assertEqual('screenshot');
    });

    it('has none for demo data without a capture or an unknown capture', 0, () => {
      expect(itemSource(item('', ''), captures)).assertUndefined();
      expect(itemSource(item('gone', ''), captures)).assertUndefined();
    });
  });

  describe('itemAsSuggestion', () => {
    it('carries title, detail and start to the calendar', 0, () => {
      const s = itemAsSuggestion(item('c1', '2026-12-11T20:00'));
      expect(s.title).assertEqual('Concert');
      expect(s.summary).assertEqual('Old Tram Depot');
      expect(s.start).assertEqual('2026-12-11T20:00');
      expect(s.end).assertEqual('');
      expect(s.actionable).assertTrue();
    });
  });

  describe('what a capture became', () => {
    const waiting: Capture = { id: 'c1', createdAt: 1, source: 'note', text: 'x', status: 'new' };
    const read: Capture = { id: 'c1', createdAt: 1, source: 'note', text: 'x', status: 'digested' };
    const unreadable: Capture = { id: 'c1', createdAt: 1, source: 'photo', text: 'x', status: 'failed' };

    it('keeps a finished task in the history instead of saying nothing came of it', 0, () => {
      const done: Item = item('c1', '');
      done.status = 'done';
      expect(captureOutcome(read, [done])).assertEqual('items');
      expect(itemsOfCapture('c1', [done]).length).assertEqual(1);
    });

    it('lists the open items before the finished ones and leaves other captures out', 0, () => {
      const done: Item = item('c1', '');
      done.id = 'done';
      done.status = 'done';
      const open: Item = item('c1', '');
      open.id = 'open';
      const other: Item = item('c2', '');
      other.id = 'other';
      expect(itemsOfCapture('c1', [done, other, open]).map((i: Item) => i.id).join()).assertEqual('open,done');
    });

    it('says nothing only after a run looked at it and made no item', 0, () => {
      expect(captureOutcome(read, [])).assertEqual('nothing');
      expect(captureOutcome(read, [item('c2', '')])).assertEqual('nothing');
    });

    it('says it waits before a run, and is tried again after a failed one', 0, () => {
      expect(captureOutcome(waiting, [])).assertEqual('waiting');
      expect(captureOutcome(unreadable, [])).assertEqual('retry');
    });

    it('does not hand the items without a capture to a capture', 0, () => {
      expect(itemsOfCapture('', [item('', '')]).length).assertEqual(0);
    });
  });

  describe('copyItems', () => {
    it('copies every field and keeps the demo flag only where it was', 0, () => {
      const demo: Item = item('c1', '2026-12-11T20:00');
      demo.demo = true;
      const copies: Item[] = copyItems([demo, item('', '')]);
      expect(JSON.stringify(copies)).assertEqual(JSON.stringify([demo, item('', '')]));
      expect(copies[1].demo).assertUndefined();
    });

    it('shares nothing with the original', 0, () => {
      const original: Item[] = [item('c1', '')];
      const copies: Item[] = copyItems(original);
      copies[0].status = 'done';
      expect(original[0].status).assertEqual('open');
    });
  });

  describe('planCount', () => {
    it('adds up the plans of all groups', 0, () => {
      expect(planCount([{ group: 'films', plans: [item('', ''), item('', '')] }, { group: 'games', plans: [item('', '')] }]))
        .assertEqual(3);
      expect(planCount([])).assertEqual(0);
    });
  });
}

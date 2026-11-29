import { describe, expect, it } from '@ohos/hypium';
import { Capture } from '../../main/ets/model/Capture';
import { Item } from '../../main/ets/model/Item';
import { copyItems, itemAsSuggestion, itemSource, itemWhen, planCount } from '../../main/ets/components/ItemFormat';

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

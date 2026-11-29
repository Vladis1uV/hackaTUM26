import { describe, expect, it } from '@ohos/hypium';
import { Capture } from '../../main/ets/model/Capture';
import { HistoryText } from '../../main/ets/model/History';
import { HISTORY_DAYS } from '../../main/ets/model/Night';
import {
  capHistory, firstHistoryDay, HISTORY_SEND_CHARS, HISTORY_SEND_LIMIT, historyBefore, localDay, readHistoryText,
  withinHistory, withoutDemoMonth
} from '../../main/ets/data/HistoryRules';
import { demoMonth, withDemoMonth } from '../../main/ets/data/DemoMonth';
import { InboxFiles, ListLoad, loadListFile } from '../../main/ets/data/InboxRecovery';

const NOW: number = new Date(2026, 10, 29, 22, 0).getTime();
const DAY_MS: number = 24 * 60 * 60 * 1000;

function entry(daysAgo: number, text: string, demo: boolean = false): HistoryText {
  return { day: localDay(NOW - daysAgo * DAY_MS), source: 'screenshot', text: text, demo: demo };
}

function capture(id: string, daysAgo: number, status: 'new' | 'read' | 'failed', text: string): Capture {
  return { id: id, createdAt: NOW - daysAgo * DAY_MS, source: 'photo', text: text, status: status };
}

class FakeFiles implements InboxFiles {
  readonly texts: Map<string, string> = new Map<string, string>();

  exists(path: string): boolean {
    return this.texts.has(path);
  }

  readText(path: string): string {
    return this.texts.get(path) as string;
  }

  rename(from: string, to: string): void {
    this.texts.set(to, this.texts.get(from) as string);
    this.texts.delete(from);
  }
}

export default function historyTest() {
  describe('the 30-day history', () => {
    it('keeps the last HISTORY_DAYS days, today included', 0, () => {
      expect(HISTORY_DAYS).assertEqual(30);
      const kept: HistoryText[] = withinHistory([entry(0, 'today'), entry(30, 'edge'), entry(31, 'too old')], NOW);
      expect(kept.map((e: HistoryText) => e.text).join()).assertEqual('today,edge');
      expect(firstHistoryDay(NOW)).assertEqual(localDay(NOW - 30 * DAY_MS));
    });

    it('is the read captures and the stored month before today, newest first', 0, () => {
      const captures: Capture[] = [
        capture('today', 0, 'read', 'saved today'),
        capture('yesterday', 1, 'read', 'saved yesterday'),
        capture('failed', 2, 'failed', ''),
        capture('old', 40, 'read', 'too old')
      ];
      const history: HistoryText[] = historyBefore(captures, [entry(3, 'demo three days ago', true)], NOW);
      expect(history.map((e: HistoryText) => e.text).join()).assertEqual('saved yesterday,demo three days ago');
      expect(history[0].demo).assertFalse();
    });

    it('caps what is sent at the entry limit, newest kept', 0, () => {
      const many: HistoryText[] = [];
      for (let i = 0; i < HISTORY_SEND_LIMIT + 20; i++) {
        many.push(entry(i % 30, `t${i}`));
      }
      const sent: HistoryText[] = capHistory(many);
      expect(sent.length).assertEqual(HISTORY_SEND_LIMIT);
      expect(sent[0].text).assertEqual('t0');
    });

    it('caps what is sent at the character limit, and stops at the first entry that would pass it', 0, () => {
      const long: string = 'x'.repeat(6000);
      const sent: HistoryText[] = capHistory([entry(1, long), entry(2, long), entry(3, long), entry(4, 'short')]);
      expect(sent.length).assertEqual(2);
      expect(HISTORY_SEND_CHARS).assertEqual(15000);
    });

    it('removes only demo entries', 0, () => {
      const left: HistoryText[] = withoutDemoMonth([entry(1, 'mine'), entry(2, 'demo', true)]);
      expect(left.map((e: HistoryText) => e.text).join()).assertEqual('mine');
    });
  });

  describe('the demo month', () => {
    it('is a month of demo texts, all within the history', 0, () => {
      const month: HistoryText[] = demoMonth(NOW);
      expect(month.length >= 30).assertTrue();
      expect(month.every((e: HistoryText) => e.demo)).assertTrue();
      expect(withinHistory(month, NOW).length).assertEqual(month.length);
      expect(month.every((e: HistoryText) => e.day < localDay(NOW))).assertTrue();
    });

    it('agrees with the demo calls: Mom and the colleague Lena appear, concerts and sport never', 0, () => {
      const all: string = demoMonth(NOW).map((e: HistoryText) => e.text.toLowerCase()).join('\n');
      expect(all.includes('mom')).assertTrue();
      expect(all.includes('lena')).assertTrue();
      expect(all.includes('concert') || all.includes('tickets') || all.includes('match')).assertFalse();
    });

    it('is not doubled when loaded twice, and keeps the person\'s own entries', 0, () => {
      const once: HistoryText[] = withDemoMonth([entry(1, 'mine')], NOW);
      const twice: HistoryText[] = withDemoMonth(once, NOW);
      expect(twice.length).assertEqual(once.length);
      expect(twice.filter((e: HistoryText) => !e.demo).length).assertEqual(1);
    });
  });

  describe('history.json', () => {
    it('reads good entries, drops bad ones and keeps demo only when true', 0, () => {
      const files: FakeFiles = new FakeFiles();
      files.texts.set('/h.json', '[{"day":"2026-11-28","source":"photo","text":"a","demo":true},' +
        '{"day":"2026-11-28","source":"screenshot","text":"b","demo":"yes"},' +
        '{"day":"yesterday","source":"photo","text":"c"},{"day":"2026-11-28","source":"note","text":"d"}]');
      const loaded: ListLoad<HistoryText> = loadListFile<HistoryText>(files, '/h.json', NOW, readHistoryText);
      expect(loaded.state).assertEqual('read');
      expect(loaded.entries.length).assertEqual(2);
      expect(loaded.entries[0].demo).assertTrue();
      expect(loaded.entries[1].demo).assertFalse();
      expect(loaded.dropped).assertEqual(2);
    });

    it('sets an unreadable file aside instead of reading it as empty', 0, () => {
      const files: FakeFiles = new FakeFiles();
      files.texts.set('/h.json', 'not json');
      const loaded: ListLoad<HistoryText> = loadListFile<HistoryText>(files, '/h.json', NOW, readHistoryText);
      expect(loaded.state).assertEqual('setAside');
      expect(files.exists('/h.json')).assertFalse();
    });
  });
}

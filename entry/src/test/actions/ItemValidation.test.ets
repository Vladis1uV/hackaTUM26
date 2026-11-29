import { describe, expect, it } from '@ohos/hypium';
import { Item } from '../../main/ets/model/Item';
import { InboxFiles, ListLoad, loadListFile, ListRead, ListText } from '../../main/ets/data/InboxRecovery';
import { isLocalDay, readItems, readItemsText } from '../../main/ets/data/ItemValidation';
import { morningLists } from '../../main/ets/services/actions/Ranking';

const GOOD: string = '{"id":"i1","captureId":"c1","type":"task","group":"other","title":"Call back","detail":"",' +
  '"start":"","importance":0.7,"adjust":0,"runDay":"2026-11-28","shown":true,"snoozed":false,"status":"open"}';

const PATH: string = '/data/items.json';
const NOW: number = Date.UTC(2026, 10, 28, 22, 15, 2);

/** An in-memory folder, as in InboxRecovery.test. */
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

function parsed(text: string): Object | null {
  return JSON.parse(text) as Object | null;
}

export default function itemValidationTest() {
  describe('readItems', () => {
    it('reads a stored item as it is', 0, () => {
      const read: ListRead<Item> = readItems(parsed(`[${GOOD}]`));
      expect(read.isList).assertTrue();
      expect(read.entries.length).assertEqual(1);
      expect(read.entries[0].title).assertEqual('Call back');
      expect(read.entries[0].shown).assertTrue();
      expect(read.entries[0].demo).assertUndefined();
    });

    it('drops entries without an id, title, known type, status, importance or run day', 0, () => {
      const bad: string[] = [
        GOOD.replace('"id":"i1"', '"id":""'),
        GOOD.replace('"title":"Call back"', '"title":"  "'),
        GOOD.replace('"type":"task"', '"type":"chore"'),
        GOOD.replace('"status":"open"', '"status":"maybe"'),
        GOOD.replace('"importance":0.7', '"importance":"high"'),
        GOOD.replace('"runDay":"2026-11-28"', '"runDay":"yesterday"'),
        'null', '7', '[]'
      ];
      const read: ListRead<Item> = readItems(parsed(`[${bad.join(',')}]`));
      expect(read.entries.length).assertEqual(0);
      expect(read.dropped).assertEqual(bad.length);
    });

    it('repairs what is safe to repair', 0, () => {
      const odd: string = GOOD.replace('"group":"other"', '"group":"concerts"').replace('"importance":0.7', '"importance":3')
        .replace('"adjust":0', '"adjust":-5').replace('"start":""', '"start":"tomorrow"')
        .replace('"shown":true', '"shown":"yes"').replace('"status":"open"', '"status":"open","demo":"true"');
      const item: Item = readItems(parsed(`[${odd}]`)).entries[0];
      expect(item.group).assertEqual('other');
      expect(item.importance).assertEqual(1);
      expect(item.adjust).assertEqual(-1);
      expect(item.start).assertEqual('');
      expect(item.shown).assertFalse();
      expect(item.demo).assertUndefined();
    });

    it('keeps a plan group it knows and makes an unknown one other', 0, () => {
      const plan: string = GOOD.replace('"type":"task"', '"type":"plan"');
      expect(readItems(parsed(`[${plan.replace('"group":"other"', '"group":"films"')}]`)).entries[0].group)
        .assertEqual('films');
      expect(readItems(parsed(`[${plan.replace('"group":"other"', '"group":"opera"')}]`)).entries[0].group)
        .assertEqual('other');
    });

    it('drops an item whose run day is not a real day, so it cannot become the newest run', 0, () => {
      const damaged: string = GOOD.replace('"id":"i1"', '"id":"bad"').replace('"runDay":"2026-11-28"', '"runDay":"2026-99-99"');
      const read: ListRead<Item> = readItems(parsed(`[${GOOD},${damaged}]`));
      expect(read.entries.length).assertEqual(1);
      expect(read.dropped).assertEqual(1);
      expect(morningLists(read.entries).fromLastNight.length).assertEqual(1);
    });

    it('isLocalDay accepts real days only', 0, () => {
      expect(isLocalDay('2026-11-28')).assertTrue();
      expect(isLocalDay('2028-02-29')).assertTrue();
      expect(isLocalDay('2026-02-29')).assertFalse();
      expect(isLocalDay('2026-13-01')).assertFalse();
      expect(isLocalDay('2026-00-10')).assertFalse();
      expect(isLocalDay('2026-11-31')).assertFalse();
      expect(isLocalDay('26-11-28')).assertFalse();
    });

    it('keeps only the first record of an id', 0, () => {
      const read: ListRead<Item> = readItems(parsed(`[${GOOD},${GOOD.replace('Call back', 'Second')}]`));
      expect(read.entries.length).assertEqual(1);
      expect(read.entries[0].title).assertEqual('Call back');
      expect(read.dropped).assertEqual(1);
    });

    it('marks only a true demo flag', 0, () => {
      const demo: string = GOOD.replace('"status":"open"', '"status":"open","demo":true');
      expect(readItems(parsed(`[${demo}]`)).entries[0].demo).assertTrue();
    });
  });

  describe('items.json recovery', () => {
    it('calls text corrupt when it is not a list of items', 0, () => {
      const cases: string[] = ['{', '{"items":[]}', '[{"title":"x"}]'];
      for (const text of cases) {
        const read: ListText<Item> = readItemsText(text);
        expect(read.corrupt).assertTrue();
      }
      expect(readItemsText('').corrupt).assertFalse();
      expect(readItemsText('[]').corrupt).assertFalse();
    });

    it('sets an unreadable items.json aside instead of reading it as empty', 0, () => {
      const files: FakeFiles = new FakeFiles();
      files.texts.set(PATH, 'not json');
      const loaded: ListLoad<Item> = loadListFile<Item>(files, PATH, NOW, readItemsText);
      expect(loaded.state).assertEqual('setAside');
      expect(loaded.setAsideTo).assertEqual(`${PATH}.corrupt-20261128T221502Z`);
      expect(files.texts.get(loaded.setAsideTo)).assertEqual('not json');
      expect(files.exists(PATH)).assertFalse();
    });

    it('reads a good items.json', 0, () => {
      const files: FakeFiles = new FakeFiles();
      files.texts.set(PATH, `[${GOOD}]`);
      const loaded: ListLoad<Item> = loadListFile<Item>(files, PATH, NOW, readItemsText);
      expect(loaded.state).assertEqual('read');
      expect(loaded.entries.length).assertEqual(1);
    });
  });
}

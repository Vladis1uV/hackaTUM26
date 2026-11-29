import { describe, expect, it } from '@ohos/hypium';
import {
  IGNORED_STEP, Item, ItemType, KnownItem, MORNING_LIMIT, NightResult, PLAN_LIMIT, PlanGroup, RankedItem,
  REMIND_LATER_STEP
} from '../../main/ets/model/Item';
import {
  applyNight, byRank, GroupedPlans, knownItems, markDone, MorningLists, morningLists, plansByGroup, remindLater
} from '../../main/ets/services/actions/Ranking';

const LAST: string = '2026-11-28';
const OLDER: string = '2026-11-27';
const TONIGHT: string = '2026-11-29';

function itemOf(id: string, type: ItemType, importance: number, runDay: string, group: PlanGroup = 'other'): Item {
  return {
    id: id,
    captureId: `c-${id}`,
    type: type,
    group: type === 'plan' ? group : 'other',
    title: `title ${id}`,
    detail: '',
    start: '',
    importance: importance,
    adjust: 0,
    runDay: runDay,
    shown: false,
    snoozed: false,
    status: 'open'
  };
}

function tasks(prefix: string, count: number, importance: number, runDay: string): Item[] {
  const made: Item[] = [];
  for (let i = 0; i < count; i++) {
    made.push(itemOf(`${prefix}${i}`, 'task', importance - i * 0.01, runDay));
  }
  return made;
}

function ids(items: Item[]): string[] {
  return items.map((item: Item) => item.id);
}

function near(actual: number, expected: number): boolean {
  return Math.abs(actual - expected) < 1e-9;
}

function find(items: Item[], id: string): Item {
  return items.find((item: Item) => item.id === id) as Item;
}

function ranked(captureId: string, type: ItemType, importance: number, group: PlanGroup = 'other'): RankedItem {
  return {
    captureId: captureId, type: type, group: group, title: `new ${captureId}`, detail: '', start: '',
    importance: importance
  };
}

const NOTHING: NightResult = { items: [], updates: [] };

export default function rankingTest() {
  describe('morningLists', () => {
    it('splits open tasks by run day, highest rank first', 0, () => {
      const items: Item[] = [
        itemOf('a', 'task', 0.7, LAST), itemOf('b', 'task', 0.9, LAST), itemOf('c', 'task', 0.3, OLDER),
        itemOf('d', 'task', 0.5, OLDER), itemOf('p', 'plan', 0.99, LAST, 'films')
      ];
      const lists: MorningLists = morningLists(items);
      expect(ids(lists.fromLastNight).join()).assertEqual('b,a');
      expect(ids(lists.earlier).join()).assertEqual('d,c');
    });

    it('keeps last night tasks under the threshold out of both lists', 0, () => {
      const lists: MorningLists = morningLists([itemOf('low', 'task', 0.59, LAST), itemOf('ok', 'task', 0.6, LAST)]);
      expect(ids(lists.fromLastNight).join()).assertEqual('ok');
      expect(lists.earlier.length).assertEqual(0);
    });

    it('counts the user adjustment in the threshold', 0, () => {
      const raised: Item = itemOf('r', 'task', 0.5, LAST);
      raised.adjust = 0.15;
      expect(ids(morningLists([raised]).fromLastNight).join()).assertEqual('r');
    });

    it('leaves out done and snoozed tasks', 0, () => {
      const done: Item = itemOf('done', 'task', 0.9, LAST);
      done.status = 'done';
      const snoozed: Item = itemOf('snoozed', 'task', 0.9, OLDER);
      snoozed.snoozed = true;
      const lists: MorningLists = morningLists([done, snoozed, itemOf('x', 'task', 0.8, LAST)]);
      expect(ids(lists.fromLastNight).join()).assertEqual('x');
      expect(lists.earlier.length).assertEqual(0);
    });

    it('shows at most 8, and Earlier keeps 3 places when both overflow', 0, () => {
      const lists: MorningLists = morningLists(tasks('n', 10, 0.95, LAST).concat(tasks('o', 10, 0.9, OLDER)));
      expect(lists.fromLastNight.length + lists.earlier.length).assertEqual(MORNING_LIMIT);
      expect(lists.earlier.length).assertEqual(3);
      expect(ids(lists.fromLastNight).join()).assertEqual('n0,n1,n2,n3,n4');
    });

    it('gives the free places to the other list', 0, () => {
      const fewNew: MorningLists = morningLists(tasks('n', 2, 0.95, LAST).concat(tasks('o', 10, 0.9, OLDER)));
      expect(fewNew.fromLastNight.length).assertEqual(2);
      expect(fewNew.earlier.length).assertEqual(6);
      const fewOld: MorningLists = morningLists(tasks('n', 10, 0.95, LAST).concat(tasks('o', 1, 0.9, OLDER)));
      expect(fewOld.fromLastNight.length).assertEqual(7);
      expect(fewOld.earlier.length).assertEqual(1);
      const exact: MorningLists = morningLists(tasks('n', 5, 0.95, LAST).concat(tasks('o', 3, 0.9, OLDER)));
      expect(exact.fromLastNight.length + exact.earlier.length).assertEqual(8);
    });

    it('is empty for no items', 0, () => {
      const lists: MorningLists = morningLists([]);
      expect(lists.fromLastNight.length + lists.earlier.length).assertEqual(0);
    });
  });

  describe('plansByGroup', () => {
    it('lists the groups in PLAN_GROUPS order, ranked inside, without empty ones', 0, () => {
      const done: Item = itemOf('gone', 'plan', 0.9, LAST, 'concerts');
      done.status = 'done';
      const groups: GroupedPlans[] = plansByGroup([
        itemOf('t1', 'plan', 0.4, LAST, 'trips'), itemOf('f1', 'plan', 0.2, LAST, 'films'),
        itemOf('t2', 'plan', 0.8, OLDER, 'trips'), itemOf('task', 'task', 0.9, LAST), done
      ]);
      expect(groups.map((g: GroupedPlans) => g.group).join()).assertEqual('films,trips');
      expect(ids(groups[1].plans).join()).assertEqual('t2,t1');
    });

    it('ranks plans inside a group', 0, () => {
      const groups: GroupedPlans[] = plansByGroup([itemOf('a', 'plan', 0.2, LAST, 'cooking'),
        itemOf('b', 'plan', 0.7, LAST, 'cooking')]);
      expect(ids(groups[0].plans).join()).assertEqual('b,a');
    });
  });

  describe('markDone and remindLater', () => {
    it('Done closes a task or a plan and says whether it changed anything', 0, () => {
      const items: Item[] = [itemOf('t', 'task', 0.7, LAST), itemOf('p', 'plan', 0.5, LAST, 'games')];
      expect(markDone(items, 't')).assertTrue();
      expect(markDone(items, 'p')).assertTrue();
      expect(find(items, 't').status).assertEqual('done');
      expect(find(items, 'p').status).assertEqual('done');
      expect(markDone(items, 't')).assertFalse();
      expect(markDone(items, 'missing')).assertFalse();
    });

    it('Remind later raises the rank and hides the item', 0, () => {
      const items: Item[] = [itemOf('t', 'task', 0.7, LAST), itemOf('p', 'plan', 0.5, LAST, 'games')];
      expect(remindLater(items, 't')).assertTrue();
      expect(remindLater(items, 'p')).assertTrue();
      expect(near(find(items, 't').adjust, REMIND_LATER_STEP)).assertTrue();
      expect(find(items, 't').snoozed).assertTrue();
      expect(near(find(items, 'p').adjust, REMIND_LATER_STEP)).assertTrue();
      expect(morningLists(items).fromLastNight.length).assertEqual(0);
    });

    it('Remind later keeps adjust at most 1 and ignores done items', 0, () => {
      const high: Item = itemOf('h', 'task', 0.5, LAST);
      high.adjust = 0.95;
      const done: Item = itemOf('d', 'task', 0.5, LAST);
      done.status = 'done';
      const items: Item[] = [high, done];
      expect(remindLater(items, 'h')).assertTrue();
      expect(high.adjust).assertEqual(1);
      expect(remindLater(items, 'd')).assertFalse();
      expect(done.adjust).assertEqual(0);
    });
  });

  describe('applyNight', () => {
    it('lowers a task that was shown and ignored, but not a snoozed one', 0, () => {
      const ignored: Item = itemOf('ignored', 'task', 0.7, LAST);
      ignored.shown = true;
      const snoozed: Item = itemOf('snoozed', 'task', 0.7, LAST);
      snoozed.shown = true;
      snoozed.snoozed = true;
      snoozed.adjust = REMIND_LATER_STEP;
      const plan: Item = itemOf('plan', 'plan', 0.7, LAST, 'films');
      plan.shown = true;
      const next: Item[] = applyNight([ignored, snoozed, plan], NOTHING, [], TONIGHT);
      expect(near(find(next, 'ignored').adjust, -IGNORED_STEP)).assertTrue();
      expect(near(find(next, 'snoozed').adjust, REMIND_LATER_STEP)).assertTrue();
      expect(find(next, 'plan').adjust).assertEqual(0);
    });

    it('keeps adjust at least -1', 0, () => {
      const low: Item = itemOf('low', 'task', 0.7, LAST);
      low.adjust = -0.95;
      low.shown = true;
      expect(find(applyNight([low], NOTHING, [], TONIGHT), 'low').adjust).assertEqual(-1);
    });

    it('clears snoozed, so a reminded task is back after the next run', 0, () => {
      const snoozed: Item = itemOf('s', 'task', 0.7, OLDER);
      snoozed.snoozed = true;
      const next: Item[] = applyNight([snoozed], NOTHING, [], TONIGHT);
      expect(find(next, 's').snoozed).assertFalse();
      expect(find(next, 's').shown).assertTrue();
    });

    it('replaces the importance of updated items and keeps their adjust', 0, () => {
      const item: Item = itemOf('u', 'task', 0.2, LAST);
      item.adjust = 0.15;
      const done: Item = itemOf('d', 'task', 0.2, LAST);
      done.status = 'done';
      const next: Item[] = applyNight([item, done], { items: [], updates: [{ id: 'u', importance: 0.8 },
        { id: 'd', importance: 0.9 }, { id: 'nobody', importance: 0.9 }] }, [], TONIGHT);
      expect(find(next, 'u').importance).assertEqual(0.8);
      expect(near(find(next, 'u').adjust, 0.15)).assertTrue();
      expect(find(next, 'd').importance).assertEqual(0.2);
      expect(next.length).assertEqual(2);
    });

    it('adds the new items for the captures that were sent, with adjust 0 and the run day', 0, () => {
      const next: Item[] = applyNight([], {
        items: [ranked('c1', 'task', 0.9), ranked('c2', 'plan', 0.5, 'concerts'), ranked('c3', 'task', 0.9),
          ranked('c1', 'plan', 0.4, 'reading')],
        updates: []
      }, ['c1', 'c2'], TONIGHT);
      expect(next.length).assertEqual(3);
      const first: Item = next[0];
      expect(first.status).assertEqual('open');
      expect(first.adjust).assertEqual(0);
      expect(first.runDay).assertEqual(TONIGHT);
      expect(first.captureId).assertEqual('c1');
      expect(new Set<string>(ids(next)).size).assertEqual(3);
      expect(next.some((item: Item) => item.captureId === 'c3')).assertFalse();
      expect(next.find((item: Item) => item.captureId === 'c2')?.group).assertEqual('concerts');
    });

    it('makes the new tasks from tonight the first list, and shows them', 0, () => {
      const old: Item = itemOf('old', 'task', 0.9, LAST);
      const next: Item[] = applyNight([old], { items: [ranked('c1', 'task', 0.9)], updates: [] }, ['c1'], TONIGHT);
      const lists: MorningLists = morningLists(next);
      expect(lists.fromLastNight.length).assertEqual(1);
      expect(lists.fromLastNight[0].captureId).assertEqual('c1');
      expect(ids(lists.earlier).join()).assertEqual('old');
      expect(next.every((item: Item) => item.shown)).assertTrue();
    });

    it('marks as shown only what the morning lists show', 0, () => {
      const next: Item[] = applyNight(tasks('o', 12, 0.9, LAST), NOTHING, [], TONIGHT);
      expect(next.filter((item: Item) => item.shown).length).assertEqual(MORNING_LIMIT);
    });

    it('keeps at most 30 open plans, dropping the lowest ranked', 0, () => {
      const plans: Item[] = [];
      for (let i = 0; i < PLAN_LIMIT; i++) {
        plans.push(itemOf(`p${i}`, 'plan', 0.5 + i * 0.01, LAST, 'films'));
      }
      const done: Item = itemOf('done-plan', 'plan', 0.01, LAST, 'films');
      done.status = 'done';
      const next: Item[] = applyNight(plans.concat([done]), {
        items: [ranked('c1', 'plan', 0.99, 'films'), ranked('c2', 'plan', 0.02, 'films')], updates: []
      }, ['c1', 'c2'], TONIGHT);
      const open: Item[] = next.filter((item: Item) => item.type === 'plan' && item.status === 'open');
      expect(open.length).assertEqual(PLAN_LIMIT);
      expect(open.some((item: Item) => item.captureId === 'c1')).assertTrue();
      expect(open.some((item: Item) => item.captureId === 'c2')).assertFalse();
      expect(open.some((item: Item) => item.id === 'p0')).assertFalse();
      expect(next.some((item: Item) => item.id === 'done-plan')).assertTrue();
    });

    it('does not change the items it was given', 0, () => {
      const shown: Item = itemOf('s', 'task', 0.7, LAST);
      shown.shown = true;
      applyNight([shown], NOTHING, [], TONIGHT);
      expect(shown.adjust).assertEqual(0);
      expect(shown.shown).assertTrue();
    });
  });

  describe('knownItems and byRank', () => {
    it('hands only open items to the model, with their rank', 0, () => {
      const done: Item = itemOf('d', 'task', 0.9, LAST);
      done.status = 'done';
      const raised: Item = itemOf('r', 'plan', 0.5, LAST, 'sport');
      raised.adjust = 0.15;
      const known: KnownItem[] = knownItems([done, raised, itemOf('t', 'task', 0.3, LAST)]);
      expect(known.map((k: KnownItem) => k.id).join()).assertEqual('r,t');
      expect(near(known[0].rank, 0.65)).assertTrue();
      expect(known[0].type).assertEqual('plan');
    });

    it('orders equal ranks by the newer run day first', 0, () => {
      expect(ids(byRank([itemOf('old', 'task', 0.5, OLDER), itemOf('new', 'task', 0.5, LAST)])).join())
        .assertEqual('new,old');
    });
  });
}

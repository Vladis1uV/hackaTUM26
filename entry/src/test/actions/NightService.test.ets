import { describe, expect, it } from '@ohos/hypium';
import { Capture } from '../../main/ets/model/Capture';
import { IGNORED_STEP, Item, NightInput, NightRanker, NightResult, PLAN_GROUPS } from '../../main/ets/model/Item';
import { DEMO_PROFILE } from '../../main/ets/data/DemoProfile';
import {
  DEMO_ITEM_ID_PREFIX, demoItems, localDay, withDemoItems, withoutDemoItems
} from '../../main/ets/data/DemoItems';
import { DigestReport } from '../../main/ets/services/DigestService';
import { DigestNotifyResult } from '../../main/ets/services/actions/DigestNotice';
import {
  capturesToSend, NightOutcome, NightService, NightStorage, withArrivals
} from '../../main/ets/services/actions/NightService';
import { morningLists } from '../../main/ets/services/actions/Ranking';
import { SIMULATED_ID_PREFIX } from '../../main/ets/services/actions/SimulatedContacts';
import { captureOf } from './TestCaptures';

const NOW: number = new Date(2026, 10, 29, 7, 30).getTime();
const DAY_MS: number = 24 * 60 * 60 * 1000;

/** Answers with a fixed result or error, and keeps what it was asked. */
class FakeRanker implements NightRanker {
  calls: number = 0;
  lastInput: NightInput | undefined = undefined;
  lastKey: string = '';
  private readonly answer: NightResult | undefined;
  private readonly error: Error | undefined;

  constructor(answer: NightResult | undefined, error?: Error) {
    this.answer = answer;
    this.error = error;
  }

  async rank(input: NightInput, apiKey: string): Promise<NightResult> {
    this.calls++;
    this.lastInput = input;
    this.lastKey = apiKey;
    if (this.error !== undefined) {
      throw this.error;
    }
    return this.answer as NightResult;
  }
}

/**
 * A ranker whose answer takes a moment. While it is out, `during` runs: the place where a
 * test saves a capture the way the gallery watcher would.
 */
class DelayedRanker implements NightRanker {
  private readonly answer: NightResult | undefined;
  private readonly error: Error | undefined;
  private readonly during: () => void;

  constructor(during: () => void, answer: NightResult | undefined, error?: Error) {
    this.during = during;
    this.answer = answer;
    this.error = error;
  }

  async rank(input: NightInput, apiKey: string): Promise<NightResult> {
    await Promise.resolve();
    this.during();
    await Promise.resolve();
    if (this.error !== undefined) {
      throw this.error;
    }
    return this.answer as NightResult;
  }
}

/** The page's side of a run: the inbox it shows and saves, which the watcher appends to. */
class LiveInbox {
  captures: Capture[];
  private readonly storage: FakeStorage;

  constructor(captures: Capture[], storage: FakeStorage) {
    this.captures = captures;
    this.storage = storage;
  }

  /** What the page does when the watcher hands it a capture: a new list, saved at once. */
  arrive(capture: Capture): void {
    this.captures = this.captures.concat([capture]);
    this.storage.saveCaptures(this.captures);
  }
}

class FakeStorage implements NightStorage {
  captures: Capture[] | undefined = undefined;
  items: Item[] | undefined = undefined;
  failWith: string = '';

  saveCaptures(captures: Capture[]): void {
    if (this.failWith.length > 0) {
      throw new Error(this.failWith);
    }
    this.captures = captures;
  }

  saveItems(items: Item[]): void {
    this.items = items;
  }
}

class FakeNotify {
  reports: DigestReport[] = [];

  async notify(report: DigestReport): Promise<DigestNotifyResult> {
    this.reports.push(report);
    return { status: 'published', message: 'told' };
  }
}

function taskOf(id: string, runDay: string, shown: boolean): Item {
  return {
    id: id, captureId: '', type: 'task', group: 'other', title: `task ${id}`, detail: '', start: '',
    importance: 0.7, adjust: 0, runDay: runDay, shown: shown, snoozed: false, status: 'open'
  };
}

const ANSWER: NightResult = {
  items: [
    { captureId: 'note-1', type: 'task', group: 'other', title: 'Call the landlord', detail: '', start: '', importance: 0.9 },
    { captureId: 'photo-1', type: 'plan', group: 'concerts', title: 'Paper Lanterns', detail: '', start: '2026-12-11T20:00',
      importance: 0.6 },
    { captureId: `${SIMULATED_ID_PREFIX}1`, type: 'task', group: 'other', title: 'Call back Mum', detail: '', start: '',
      importance: 0.8 }
  ],
  updates: [{ id: 'old', importance: 0.2 }]
};

function day(captures: Capture[]): Capture[] {
  return [
    captureOf('note-1', NOW - 3600000, 'note', 'new'),
    captureOf('photo-1', NOW - 7200000, 'photo', 'failed'),
    captureOf('old-digested', NOW - 2 * DAY_MS, 'note', 'digested')
  ].concat(captures);
}

export default function nightServiceTest() {
  describe('NightService', () => {
    it('sends the waiting captures, the simulated ones, the profile and the open items in one call', 0, async () => {
      const ranker: FakeRanker = new FakeRanker(ANSWER);
      await new NightService(ranker, new FakeStorage()).run(day([]), [taskOf('old', '2026-11-28', false)], 'key', NOW);
      expect(ranker.calls).assertEqual(1);
      expect(ranker.lastKey).assertEqual('key');
      const input: NightInput = ranker.lastInput as NightInput;
      const ids: string[] = input.captures.map((c) => c.id);
      expect(ids.includes('note-1') && ids.includes('photo-1')).assertTrue();
      expect(ids.includes('old-digested')).assertFalse();
      expect(ids.filter((id: string) => id.startsWith(SIMULATED_ID_PREFIX)).length).assertEqual(3);
      expect(input.profile.habits.join()).assertEqual(DEMO_PROFILE.habits.join());
      expect(input.known.map((k) => k.id).join()).assertEqual('old');
      expect(input.now).assertEqual('2026-11-29T07:30');
    });

    it('on success applies the answer, marks the sent captures digested, saves and counts', 0, async () => {
      const storage: FakeStorage = new FakeStorage();
      const notify: FakeNotify = new FakeNotify();
      const outcome: NightOutcome = await new NightService(new FakeRanker(ANSWER), storage,
        (r: DigestReport) => notify.notify(r)).run(day([]), [taskOf('old', '2026-11-28', false)], 'key', NOW);
      expect(outcome.ok).assertTrue();
      expect(outcome.addedTasks).assertEqual(2);
      expect(outcome.addedPlans).assertEqual(1);
      expect(outcome.sent).assertEqual(5);
      const note: Capture = outcome.captures.find((c: Capture) => c.id === 'note-1') as Capture;
      const photo: Capture = outcome.captures.find((c: Capture) => c.id === 'photo-1') as Capture;
      expect(note.status).assertEqual('digested');
      expect(photo.status).assertEqual('digested');
      expect(photo.error).assertUndefined();
      expect((outcome.items.find((i: Item) => i.id === 'old') as Item).importance).assertEqual(0.2);
      expect(storage.items !== undefined && storage.items.length === 4).assertTrue();
      expect(storage.captures !== undefined).assertTrue();
      const fromCall: Item = outcome.items.find((i: Item) => i.captureId === `${SIMULATED_ID_PREFIX}1`) as Item;
      expect(fromCall.demo).assertTrue();
      expect((outcome.items.find((i: Item) => i.captureId === 'note-1') as Item).demo).assertUndefined();
      expect(fromCall.runDay).assertEqual(localDay(NOW));
      expect(notify.reports.length).assertEqual(1);
      expect(notify.reports[0].understood).assertEqual(5);
      expect(outcome.notice !== undefined && outcome.notice.status === 'published').assertTrue();
    });

    it('does not send a simulated call twice once an item came from it', 0, async () => {
      const first: NightOutcome = await new NightService(new FakeRanker(ANSWER), new FakeStorage())
        .run(day([]), [], 'key', NOW);
      const ranker: FakeRanker = new FakeRanker({ items: [], updates: [] });
      await new NightService(ranker, new FakeStorage()).run(first.captures, first.items, 'key', NOW + 60000);
      const ids: string[] = (ranker.lastInput as NightInput).captures.map((c) => c.id);
      expect(ids.includes(`${SIMULATED_ID_PREFIX}1`)).assertFalse();
      expect(ids.includes(`${SIMULATED_ID_PREFIX}2`)).assertTrue();
    });

    it('on failure keeps the items, marks the sent captures failed and returns the message', 0, async () => {
      const storage: FakeStorage = new FakeStorage();
      const items: Item[] = [taskOf('old', '2026-11-28', true)];
      const notify: FakeNotify = new FakeNotify();
      const outcome: NightOutcome = await new NightService(new FakeRanker(undefined, new Error('The key was rejected (401).')),
        storage, (r: DigestReport) => notify.notify(r)).run(day([]), items, 'bad', NOW);
      expect(outcome.ok).assertFalse();
      expect(outcome.message).assertEqual('The key was rejected (401).');
      expect(outcome.items).assertEqual(items);
      expect(items[0].shown).assertTrue();
      expect(items[0].adjust).assertEqual(0);
      const note: Capture = outcome.captures.find((c: Capture) => c.id === 'note-1') as Capture;
      expect(note.status).assertEqual('failed');
      expect(note.error).assertEqual('The key was rejected (401).');
      expect((outcome.captures.find((c: Capture) => c.id === 'old-digested') as Capture).status).assertEqual('digested');
      expect(storage.items).assertUndefined();
      expect(storage.captures !== undefined).assertTrue();
      expect(notify.reports[0].failed).assertEqual(5);
    });

    it('on an empty day does not call the model but still applies the rules', 0, async () => {
      const ranker: FakeRanker = new FakeRanker(ANSWER);
      const storage: FakeStorage = new FakeStorage();
      const shown: Item = taskOf('ignored', '2026-11-27', true);
      const simulatedDone: Capture[] = [];
      // Every simulated capture already led to an item, so nothing is left to send.
      const items: Item[] = [shown];
      for (let i = 1; i <= 3; i++) {
        const fromCall: Item = taskOf(`call-${i}`, '2026-11-28', false);
        fromCall.captureId = `${SIMULATED_ID_PREFIX}${i}`;
        items.push(fromCall);
      }
      const outcome: NightOutcome = await new NightService(ranker, storage)
        .run(simulatedDone.concat([captureOf('x', NOW - 2 * DAY_MS, 'note', 'digested')]), items, '', NOW);
      expect(ranker.calls).assertEqual(0);
      expect(outcome.ok).assertTrue();
      expect(outcome.sent).assertEqual(0);
      const ignored: Item = outcome.items.find((i: Item) => i.id === 'ignored') as Item;
      expect(Math.abs(ignored.adjust + IGNORED_STEP) < 1e-9).assertTrue();
      expect(ignored.shown).assertTrue();
      expect(storage.items !== undefined).assertTrue();
    });

    it('never throws when saving fails, and says why', 0, async () => {
      const storage: FakeStorage = new FakeStorage();
      storage.failWith = 'Disk full.';
      const outcome: NightOutcome = await new NightService(new FakeRanker(ANSWER), storage).run(day([]), [], 'key', NOW);
      expect(outcome.saved).assertFalse();
      expect(outcome.message).assertEqual('Disk full.');
    });

    it('keeps a photo that is saved while the model works, waiting for the next night', 0, async () => {
      const storage: FakeStorage = new FakeStorage();
      const inbox: LiveInbox = new LiveInbox(day([]), storage);
      const ranker: DelayedRanker = new DelayedRanker(() => {
        inbox.arrive(captureOf('late-photo', NOW, 'photo', 'new'));
      }, ANSWER);
      const outcome: NightOutcome = await new NightService(ranker, storage, undefined, undefined,
        () => inbox.captures).run(inbox.captures, [], 'key', NOW);
      expect(outcome.ok).assertTrue();
      // What a reload reads back: the last inbox that was saved.
      const reloaded: Capture[] = storage.captures as Capture[];
      const late: Capture | undefined = reloaded.find((c: Capture) => c.id === 'late-photo');
      expect(late !== undefined && late.status === 'new').assertTrue();
      expect(outcome.captures.some((c: Capture) => c.id === 'late-photo')).assertTrue();
      // The run's own work is in the same saved inbox.
      expect((reloaded.find((c: Capture) => c.id === 'note-1') as Capture).status).assertEqual('digested');
      expect(reloaded.some((c: Capture) => c.id.startsWith(SIMULATED_ID_PREFIX))).assertTrue();
      expect(reloaded.filter((c: Capture) => c.id === 'late-photo').length).assertEqual(1);
      // It was not part of this run, so the next one sends it.
      expect(capturesToSend(reloaded, outcome.items).some((c: Capture) => c.id === 'late-photo')).assertTrue();
      expect(capturesToSend(reloaded, outcome.items).some((c: Capture) => c.id === 'note-1')).assertFalse();
    });

    it('keeps a photo that is saved while a failing model call is out', 0, async () => {
      const storage: FakeStorage = new FakeStorage();
      const inbox: LiveInbox = new LiveInbox(day([]), storage);
      const ranker: DelayedRanker = new DelayedRanker(() => {
        inbox.arrive(captureOf('late-photo', NOW, 'photo', 'new'));
      }, undefined, new Error('The model could not be reached.'));
      const outcome: NightOutcome = await new NightService(ranker, storage, undefined, undefined,
        () => inbox.captures).run(inbox.captures, [], 'key', NOW);
      expect(outcome.ok).assertFalse();
      const reloaded: Capture[] = storage.captures as Capture[];
      const late: Capture | undefined = reloaded.find((c: Capture) => c.id === 'late-photo');
      expect(late !== undefined && late.status === 'new').assertTrue();
      expect(late !== undefined && late.error === undefined).assertTrue();
      expect((reloaded.find((c: Capture) => c.id === 'note-1') as Capture).status).assertEqual('failed');
      expect(outcome.captures.some((c: Capture) => c.id === 'late-photo')).assertTrue();
    });

    it('without a current inbox saves what the run started with, as before', 0, async () => {
      const storage: FakeStorage = new FakeStorage();
      const outcome: NightOutcome = await new NightService(new FakeRanker(ANSWER), storage).run(day([]), [], 'key', NOW);
      expect((storage.captures as Capture[]).length).assertEqual(outcome.captures.length);
    });

    it('withArrivals adds only the captures the result does not know, in their order', 0, () => {
      const result: Capture[] = [captureOf('a', NOW, 'note', 'digested'), captureOf('b', NOW, 'note', 'digested')];
      const current: Capture[] = [captureOf('a', NOW, 'note', 'new'), captureOf('c', NOW, 'photo', 'new'),
        captureOf('d', NOW, 'note', 'new')];
      const merged: Capture[] = withArrivals(result, current);
      expect(merged.map((c: Capture) => c.id).join()).assertEqual('a,b,c,d');
      // A capture both know keeps the run's state, not the older one.
      expect(merged[0].status).assertEqual('digested');
      expect(withArrivals(result, [result[0]]) === result).assertTrue();
    });

    it('capturesToSend leaves out what was already understood', 0, () => {
      const sent: Capture[] = capturesToSend([captureOf('a', NOW, 'note', 'new'), captureOf('b', NOW, 'note', 'added'),
        captureOf('c', NOW, 'note', 'dismissed'), captureOf('d', NOW, 'note', 'digested')], []);
      expect(sent.map((c: Capture) => c.id).join()).assertEqual('a');
    });
  });

  describe('demo items', () => {
    it('has about 6 tasks and 14 plans in at least 5 groups, ranks 0.2 to 0.9, all demo', 0, () => {
      const items: Item[] = demoItems(NOW);
      const plans: Item[] = items.filter((i: Item) => i.type === 'plan');
      expect(items.length - plans.length).assertEqual(6);
      expect(plans.length).assertEqual(14);
      expect(new Set<string>(plans.map((i: Item) => i.group)).size >= 5).assertTrue();
      expect(plans.every((i: Item) => PLAN_GROUPS.includes(i.group))).assertTrue();
      expect(Math.min(...items.map((i: Item) => i.importance))).assertEqual(0.2);
      expect(Math.max(...items.map((i: Item) => i.importance))).assertEqual(0.9);
      expect(items.every((i: Item) => i.demo === true && i.id.startsWith(DEMO_ITEM_ID_PREFIX))).assertTrue();
      expect(items.every((i: Item) => i.runDay < localDay(NOW))).assertTrue();
    });

    it('fills the morning before the first run', 0, () => {
      const lists = morningLists(demoItems(NOW));
      expect(lists.fromLastNight.length + lists.earlier.length > 0).assertTrue();
    });

    it('does not double them and keeps a Done', 0, () => {
      const once: Item[] = withDemoItems([taskOf('real', '2026-11-28', false)], NOW);
      once[0].status = 'done';
      const twice: Item[] = withDemoItems(once, NOW);
      expect(twice.length).assertEqual(21);
      expect(twice.find((i: Item) => i.id === once[0].id)?.status).assertEqual('done');
    });

    it('removes exactly the demo data', 0, () => {
      const real: Item = taskOf('real', '2026-11-28', false);
      const broken: Item = taskOf('broken-flag', '2026-11-28', false);
      const left: Item[] = withoutDemoItems(withDemoItems([real, broken], NOW));
      expect(left.map((i: Item) => i.id).join()).assertEqual('real,broken-flag');
    });
  });
}

import { Capture } from '../../model/Capture';
import { Item, NightCapture, NightInput, NightRanker, NightResult, UserProfile } from '../../model/Item';
import { DEMO_PROFILE } from '../../data/DemoProfile';
import { localDay } from '../../data/DemoItems';
import { limitNightInput } from '../understanding/NightProtocol';
import { DigestReport } from '../DigestService';
import { DigestNotifyResult } from './DigestNotice';
import { applyNight, knownItems } from './Ranking';
import { SIMULATED_ID_PREFIX, withSimulatedCaptures } from './SimulatedContacts';

/**
 * One night run: gathers what was saved, asks the ranker once, applies the answer to the
 * tasks and plans, and saves. No Kit is imported here; the stores and the notification come
 * in through `NightStorage` and `notify`, so the whole run is covered by local unit tests.
 */

/** Where a night run saves. The app passes `CaptureStore` and `ItemStore`. */
export interface NightStorage {
  saveCaptures(captures: Capture[]): void;
  saveItems(items: Item[]): void;
}

/**
 * The inbox as it is right now. A run takes a while, and a capture can be saved meanwhile
 * (the gallery watcher on the system build); the run asks for it before it saves.
 */
export type CurrentInbox = () => Capture[];

/**
 * `result` with the captures of `current` it does not know, in their order, at the end. These
 * arrived while a run was working on `result`: they keep their state and wait for the next
 * run. Returns `result` itself when there are none.
 */
export function withArrivals(result: Capture[], current: Capture[]): Capture[] {
  const known: Set<string> = new Set<string>(result.map((capture: Capture) => capture.id));
  const arrived: Capture[] = current.filter((capture: Capture) => !known.has(capture.id));
  return arrived.length === 0 ? result : result.concat(arrived);
}

/** Tells the user a run finished; the app passes `DigestNotifier.notify` with its context. */
export type NightNotify = (report: DigestReport) => Promise<DigestNotifyResult>;

/** What a night run came to. */
export interface NightOutcome {
  /** False when the ranker failed; then the items are unchanged. */
  ok: boolean;
  /** The ranker's error message as it is, or a save error; '' when all went well. */
  message: string;
  /** The inbox and the items after the run, as saved (or as they would have been saved). */
  captures: Capture[];
  items: Item[];
  /** How many captures went to the model. 0 means the model was not called. */
  sent: number;
  addedTasks: number;
  addedPlans: number;
  /** False when a store could not be written; `message` says why. */
  saved: boolean;
  /** What the notification step said, when there was one. */
  notice?: DigestNotifyResult;
}

function twoDigits(value: number): string {
  return value < 10 ? `0${value}` : `${value}`;
}

/** Device-local time as YYYY-MM-DDTHH:MM. */
export function localDateTime(millis: number): string {
  const date: Date = new Date(millis);
  return `${localDay(millis)}T${twoDigits(date.getHours())}:${twoDigits(date.getMinutes())}`;
}

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/**
 * The captures a run sends: every capture waiting for one (`new` or `failed`), and the
 * simulated calls and messages that no item came from yet. Simulated captures arrive
 * already `digested` (SimulatedContacts), so "sent before" is read from the items instead.
 */
export function capturesToSend(captures: Capture[], items: Item[]): Capture[] {
  const used: Set<string> = new Set<string>(items.map((item: Item) => item.captureId));
  return captures.filter((capture: Capture) => {
    if (capture.status === 'new' || capture.status === 'failed') {
      return true;
    }
    return capture.demo === true && capture.id.startsWith(SIMULATED_ID_PREFIX) && !used.has(capture.id);
  });
}

function nightCaptureOf(capture: Capture): NightCapture {
  return { id: capture.id, source: capture.source, savedAt: localDateTime(capture.createdAt), text: capture.text };
}

export class NightService {
  private readonly ranker: NightRanker;
  private readonly storage: NightStorage;
  private readonly notify: NightNotify | undefined;
  private readonly profile: UserProfile;
  private readonly current: CurrentInbox | undefined;

  constructor(ranker: NightRanker, storage: NightStorage, notify?: NightNotify, profile?: UserProfile,
    current?: CurrentInbox) {
    this.ranker = ranker;
    this.storage = storage;
    this.notify = notify;
    this.profile = profile !== undefined ? profile : DEMO_PROFILE;
    this.current = current;
  }

  /**
   * Runs the night for `now` (epoch milliseconds). Never throws. The sent captures are
   * updated in place: `digested` on success, `failed` with the message on failure. On failure
   * the items are not changed at all. With nothing to send the model is not called, but the
   * ignored-task rule and the new morning lists still apply. A capture saved while the run
   * worked (see `CurrentInbox`) is kept as it is, in what is saved and in the outcome.
   */
  async run(captures: Capture[], items: Item[], apiKey: string, now: number): Promise<NightOutcome> {
    const inbox: Capture[] = withSimulatedCaptures(captures, now);
    const runDay: string = localDay(now);
    const input: NightInput = limitNightInput({
      now: localDateTime(now),
      profile: this.profile,
      captures: capturesToSend(inbox, items).map(nightCaptureOf),
      known: knownItems(items)
    });
    const sentIds: string[] = input.captures.map((c: NightCapture) => c.id);
    const sent: Capture[] = inbox.filter((capture: Capture) => sentIds.includes(capture.id));

    let result: NightResult = { items: [], updates: [] };
    if (sent.length > 0) {
      try {
        result = await this.ranker.rank(input, apiKey);
      } catch (e) {
        const message: string = errorMessage(e as Object);
        for (const capture of sent) {
          capture.status = 'failed';
          capture.error = message;
        }
        const failed: NightOutcome = {
          ok: false, message: message, captures: inbox, items: items, sent: sent.length, addedTasks: 0, addedPlans: 0,
          saved: true
        };
        this.save(failed);
        await this.tell(failed, { processed: sent.length, understood: 0, failed: sent.length });
        return failed;
      }
    }

    const before: Set<string> = new Set<string>(items.map((item: Item) => item.id));
    const demoCaptures: Set<string> =
      new Set<string>(sent.filter((c: Capture) => c.demo === true).map((c: Capture) => c.id));
    const next: Item[] = applyNight(items, result, sentIds, runDay);
    let addedTasks: number = 0;
    let addedPlans: number = 0;
    for (const item of next) {
      if (before.has(item.id)) {
        continue;
      }
      // An item made from a simulated call is demo data too, and goes with "Remove demo data".
      if (demoCaptures.has(item.captureId)) {
        item.demo = true;
      }
      if (item.type === 'task') {
        addedTasks++;
      } else {
        addedPlans++;
      }
    }
    for (const capture of sent) {
      if (capture.status === 'new' || capture.status === 'failed') {
        capture.status = 'digested';
        capture.error = undefined;
      }
    }
    const done: NightOutcome = {
      ok: true, message: '', captures: inbox, items: next, sent: sent.length, addedTasks: addedTasks,
      addedPlans: addedPlans, saved: true
    };
    this.save(done);
    await this.tell(done, { processed: sent.length, understood: sent.length, failed: 0 });
    return done;
  }

  /**
   * Saves the inbox (simulated captures may have been added, captures changed status) and,
   * after a successful run, the items. A failed save is told in the outcome, never thrown.
   */
  private save(outcome: NightOutcome): void {
    try {
      // Read at the last moment and with no await before the write, so nothing saved during
      // the model call is overwritten by the inbox the run started with.
      if (this.current !== undefined) {
        outcome.captures = withArrivals(outcome.captures, this.current());
      }
      this.storage.saveCaptures(outcome.captures);
      if (outcome.ok) {
        this.storage.saveItems(outcome.items);
      }
    } catch (e) {
      outcome.saved = false;
      const problem: string = errorMessage(e as Object);
      outcome.message = outcome.message.length > 0 ? `${outcome.message} ${problem}` : problem;
    }
  }

  private async tell(outcome: NightOutcome, report: DigestReport): Promise<void> {
    if (this.notify === undefined) {
      return;
    }
    try {
      outcome.notice = await this.notify(report);
    } catch (e) {
      // The notifier never throws by contract; a broken one must not undo a finished run.
    }
  }
}

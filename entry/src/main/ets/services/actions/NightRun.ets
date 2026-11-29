import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../../model/Capture';
import { CallRecord } from '../../model/Calls';
import { HISTORY_DAYS, Suggestion } from '../../model/Night';
import { CaptureStore } from '../../data/CaptureStore';
import { HistoryStore } from '../../data/HistoryStore';
import { localDay } from '../../data/HistoryRules';
import { Settings } from '../../data/Settings';
import { SuggestionStore } from '../../data/SuggestionStore';
import { withNewSuggestions } from '../../data/SuggestionRules';
import { NightAnswer } from '../understanding/NightAnswer';
import { OpenAiNightJudge } from '../understanding/OpenAiNightJudge';
import { CallLog } from './CallLog';
import { util } from '@kit.ArkTS';
import { CaptureSink, GalleryIngest } from './GalleryIngest';
import { catchUpGallery } from './GalleryWatcher';
import { chooseRecognizer } from '../understanding/OpenAiVisionRecognizer';
import { isEmptyNight, NightPlan, planNight } from './NightPlan';
import { updateWidgets } from '../../widget/WidgetUpdater';

/** Adds the captures of a catch-up straight to the inbox file, for a run without the Home page. */
class StoreSink implements CaptureSink {
  private readonly store: CaptureStore;
  private captures: Capture[];

  constructor(store: CaptureStore) {
    this.store = store;
    this.captures = store.load();
  }

  hasImage(uri: string): boolean {
    return this.captures.some((c: Capture) => c.imageUri === uri);
  }

  add(capture: Capture): boolean {
    const next: Capture[] = this.captures.concat([capture]);
    try {
      this.store.save(next);
    } catch (e) {
      return false;
    }
    this.captures = next;
    return true;
  }
}

const TAG: string = 'NightRun';

/** What a night run came to; `message` can be shown as it is. */
export interface NightRunResult {
  ok: boolean;
  message: string;
  sentCaptures: number;
  sentCalls: number;
  /** Suggestions stored by this run. */
  added: number;
  /** Suggestions the answer had that broke a rule and were left out. */
  dropped: number;
}

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/**
 * One night (T-603): the day's captures and calls, with the last 30 days, go to the model in one
 * call; the suggestions it returns are stored, and what was sent is marked so the next run does
 * not send it again. A failure stores nothing and leaves the items for the next run. Never throws.
 */
export class NightRun {
  async run(context: common.UIAbilityContext, now: number = Date.now()): Promise<NightRunResult> {
    const result: NightRunResult = { ok: false, message: '', sentCaptures: 0, sentCalls: 0, added: 0, dropped: 0 };
    try {
      // Images added while the app was closed join tonight's run.
      const key: string = new Settings(context).getOpenAiApiKey();
      await catchUpGallery(context, new GalleryIngest(() => chooseRecognizer(key),
        new StoreSink(new CaptureStore(context.filesDir)), () => util.generateRandomUUID(), () => Date.now()));
      const captures: Capture[] = new CaptureStore(context.filesDir).load();
      const calls: CallRecord[] = await new CallLog(context).recent(HISTORY_DAYS, now);
      const store: SuggestionStore = new SuggestionStore(context.filesDir);
      const sent: string[] = store.sentIds();
      const plan: NightPlan = planNight(captures, calls, new HistoryStore(context.filesDir).load(), sent, now);
      for (const c of plan.request.day.calls) {
        hilog.info(0x0001, TAG, 'day call %{public}s %{public}s %{public}s demo=%{public}s', c.id,
          c.name.length > 0 ? c.name : c.number, c.state, String(c.demo));
      }
      result.sentCaptures = plan.request.day.captures.length;
      result.sentCalls = plan.request.day.calls.length;
      if (isEmptyNight(plan)) {
        result.ok = true;
        return result;
      }
      const runDay: string = localDay(now);
      const answer: NightAnswer = await new OpenAiNightJudge().judge(plan.request,
        new Settings(context).getOpenAiApiKey(), runDay, (sourceId: string) => `sug-${runDay}-${sourceId}`);
      // Name the day's images in the list.
      if (answer.labels.length > 0) {
        const inbox: CaptureStore = new CaptureStore(context.filesDir);
        const all: Capture[] = inbox.load();
        for (const named of answer.labels) {
          const capture: Capture | undefined = all.find((c: Capture) => c.id === named.captureId);
          if (capture !== undefined) {
            capture.label = named.label;
          }
        }
        inbox.save(all);
      }
      const stored: Suggestion[] = store.load();
      const next: Suggestion[] = withNewSuggestions(stored, answer.suggestions);
      store.save(next);
      store.saveSentIds(sent.concat(plan.sentIds));
      result.ok = true;
      result.added = next.length - stored.length;
      await updateWidgets(context);
      result.dropped = answer.dropped;
      hilog.info(0x0001, TAG, 'night run: sent %{public}d captures and %{public}d calls, %{public}d history texts; ' +
        'stored %{public}d suggestions, dropped %{public}d', result.sentCaptures, result.sentCalls,
        plan.request.history.texts.length, result.added, result.dropped);
      for (const s of answer.suggestions) {
        hilog.info(0x0001, TAG, 'suggestion %{public}s %{public}s "%{public}s" start=%{public}s query=%{public}s',
          s.source, String(s.unusual), s.title, s.start, s.searchQuery);
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'night run failed: %{public}s', JSON.stringify(e));
      result.ok = false;
      result.message = errorMessage(e as Object);
    }
    return result;
  }
}

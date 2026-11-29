import { common } from '@kit.AbilityKit';
import { formBindingData, formProvider } from '@kit.FormKit';
import { preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Suggestion } from '../../model/Night';
import { SuggestionStore } from '../../data/SuggestionStore';
import { closeSuggestion, widgetSuggestions } from '../../data/SuggestionRules';

const TAG: string = 'WidgetFeed';
const STORE: string = 'widget';
const KEY_IDS: string = 'formIds';

/** One suggestion as the card shows it. Kept flat: the card gets plain JSON. */
export interface CardItem {
  id: string;
  title: string;
  why: string;
  source: string;
  when: string;
  cal: boolean;
  look: boolean;
  call: boolean;
}

export interface CardData {
  items: CardItem[];
  count: number;
  demo: boolean;
}

function readableWhen(start: string): string {
  // YYYY-MM-DDTHH:MM -> DD.MM HH:MM
  if (start.length < 16) {
    return '';
  }
  return `${start.substring(8, 10)}.${start.substring(5, 7)} ${start.substring(11, 16)}`;
}

export function cardData(all: Suggestion[]): CardData {
  const shown: Suggestion[] = widgetSuggestions(all);
  const items: CardItem[] = shown.map((s: Suggestion): CardItem => ({
    id: s.id,
    title: s.title,
    why: s.why,
    source: s.source,
    when: readableWhen(s.start),
    cal: s.source !== 'call' && s.start.length > 0,
    look: s.searchQuery.length > 0,
    call: s.source === 'call' && s.callNumber.length > 0
  }));
  return { items: items, count: items.length, demo: shown.some((s: Suggestion) => s.demo) };
}

function prefs(context: common.Context): preferences.Preferences {
  return preferences.getPreferencesSync(context, { name: STORE });
}

function formIds(context: common.Context): string[] {
  return prefs(context).getSync(KEY_IDS, []) as string[];
}

function saveFormIds(context: common.Context, ids: string[]): void {
  const p: preferences.Preferences = prefs(context);
  p.putSync(KEY_IDS, ids);
  p.flushSync();
}

/** The widget's data and the list of placed widgets. Never throws. */
export class WidgetFeed {
  static current(context: common.Context): CardData {
    try {
      return cardData(new SuggestionStore(context.filesDir).load());
    } catch (e) {
      hilog.error(0x0001, TAG, 'load failed: %{public}s', JSON.stringify(e));
      return { items: [], count: 0, demo: false };
    }
  }

  static binding(context: common.Context): formBindingData.FormBindingData {
    return formBindingData.createFormBindingData(WidgetFeed.current(context));
  }

  static added(context: common.Context, formId: string): void {
    const ids: string[] = formIds(context).filter((id: string) => id !== formId);
    ids.push(formId);
    saveFormIds(context, ids);
  }

  static removed(context: common.Context, formId: string): void {
    saveFormIds(context, formIds(context).filter((id: string) => id !== formId));
  }

  /** Pushes the current suggestions to every placed widget. */
  static async refresh(context: common.Context): Promise<void> {
    const ids: string[] = formIds(context);
    const keep: string[] = [];
    for (const id of ids) {
      try {
        await formProvider.updateForm(id, WidgetFeed.binding(context));
        keep.push(id);
      } catch (e) {
        hilog.warn(0x0001, TAG, 'update of form %{public}s failed: %{public}s', id, JSON.stringify(e));
      }
    }
    if (keep.length !== ids.length) {
      saveFormIds(context, keep);
    }
    hilog.info(0x0001, TAG, 'refreshed %{public}d widgets', keep.length);
  }

  /** Marks a suggestion done or dismissed and refreshes the widgets. */
  static async close(context: common.Context, id: string, status: 'done' | 'dismissed'): Promise<Suggestion | undefined> {
    let found: Suggestion | undefined = undefined;
    try {
      const store: SuggestionStore = new SuggestionStore(context.filesDir);
      const all: Suggestion[] = store.load();
      found = all.find((s: Suggestion) => s.id === id);
      if (closeSuggestion(all, id, status)) {
        store.save(all);
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'close failed: %{public}s', JSON.stringify(e));
    }
    await WidgetFeed.refresh(context);
    return found;
  }

  /** Demo: every suggestion back to open. Returns how many changed. */
  static async reopenAll(context: common.Context): Promise<number> {
    const store: SuggestionStore = new SuggestionStore(context.filesDir);
    const all: Suggestion[] = store.load();
    let changed: number = 0;
    for (const s of all) {
      if (s.status !== 'open') {
        s.status = 'open';
        changed++;
      }
    }
    store.save(all);
    await WidgetFeed.refresh(context);
    return changed;
  }

  /** Demo: forget all suggestions and what was sent, so the next night run judges everything again. */
  static async forgetNights(context: common.Context): Promise<number> {
    const store: SuggestionStore = new SuggestionStore(context.filesDir);
    const count: number = store.load().length;
    store.save([]);
    store.saveSentIds([]);
    await WidgetFeed.refresh(context);
    return count;
  }

  static find(context: common.Context, id: string): Suggestion | undefined {
    try {
      return new SuggestionStore(context.filesDir).load().find((s: Suggestion) => s.id === id);
    } catch (e) {
      return undefined;
    }
  }
}

import { formBindingData, formProvider } from '@kit.FormKit';
import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { SuggestionStore } from '../data/SuggestionStore';
import { widgetData } from './WidgetData';

const TAG: string = 'WidgetUpdater';
const STORE: string = 'widgets';
const KEY_IDS: string = 'formIds';

function idsStore(context: common.Context): preferences.Preferences {
  return preferences.getPreferencesSync(context, { name: STORE });
}

/** The ids of every placed widget, kept so a night run can update them all. */
export function widgetIds(context: common.Context): string[] {
  const raw: string = idsStore(context).getSync(KEY_IDS, '[]') as string;
  try {
    const ids: string[] = JSON.parse(raw) as string[];
    return Array.isArray(ids) ? ids : [];
  } catch (e) {
    return [];
  }
}

export function rememberWidget(context: common.Context, formId: string): void {
  const ids: string[] = widgetIds(context).filter((id: string) => id !== formId).concat([formId]);
  const store: preferences.Preferences = idsStore(context);
  store.putSync(KEY_IDS, JSON.stringify(ids));
  store.flush();
}

export function forgetWidget(context: common.Context, formId: string): void {
  const store: preferences.Preferences = idsStore(context);
  store.putSync(KEY_IDS, JSON.stringify(widgetIds(context).filter((id: string) => id !== formId)));
  store.flush();
}

/** The card's data from the stored suggestions. */
export function cardData(context: common.Context): formBindingData.FormBindingData {
  return formBindingData.createFormBindingData(widgetData(new SuggestionStore(context.filesDir).load()));
}

/** Redraws every placed widget from the stored suggestions. Never throws. */
export async function updateWidgets(context: common.Context): Promise<void> {
  for (const id of widgetIds(context)) {
    try {
      await formProvider.updateForm(id, cardData(context));
    } catch (e) {
      hilog.warn(0x0001, TAG, 'could not update widget %{public}s: %{public}s', id, JSON.stringify(e));
    }
  }
}

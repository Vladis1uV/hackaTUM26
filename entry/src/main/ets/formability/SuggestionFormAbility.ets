import { FormExtensionAbility, formBindingData } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Suggestion } from '../model/Night';
import { SuggestionStore } from '../data/SuggestionStore';
import { closeSuggestion } from '../data/SuggestionRules';
import { cardData, forgetWidget, rememberWidget, updateWidgets } from '../widget/WidgetUpdater';

const TAG: string = 'SuggestionForm';
const FORM_ID_KEY: string = 'ohos.extra.param.key.form_identity';

interface CardMessage {
  widgetAction: string;
  suggestionId: string;
}

/**
 * The home-screen widget (T-604). Dismiss is handled here, without opening the app; the other
 * buttons open the app, which needs a window for the calendar permission and to start the
 * browser or the Phone app.
 */
export default class SuggestionFormAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    const formId: string = want.parameters !== undefined ? want.parameters[FORM_ID_KEY] as string : '';
    if (formId !== undefined && formId.length > 0) {
      rememberWidget(this.context, formId);
    }
    return cardData(this.context);
  }

  onUpdateForm(formId: string): void {
    updateWidgets(this.context);
  }

  onRemoveForm(formId: string): void {
    forgetWidget(this.context, formId);
  }

  onFormEvent(formId: string, message: string): void {
    try {
      const event: CardMessage = JSON.parse(message) as CardMessage;
      if (event.widgetAction === 'dismiss') {
        const store: SuggestionStore = new SuggestionStore(this.context.filesDir);
        const all: Suggestion[] = store.load();
        if (closeSuggestion(all, event.suggestionId, 'dismissed')) {
          store.save(all);
        }
      }
    } catch (e) {
      hilog.error(0x0001, TAG, 'widget event failed: %{public}s', JSON.stringify(e));
    }
    updateWidgets(this.context);
  }
}

import { formBindingData, FormExtensionAbility, formInfo } from '@kit.FormKit';
import { Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { WidgetFeed } from '../services/actions/WidgetFeed';

interface CardMessage {
  op?: string;
  id?: string;
}

/** The home-screen card. Dismiss is handled here, without opening the app. */
export default class WidgetAbility extends FormExtensionAbility {
  onAddForm(want: Want): formBindingData.FormBindingData {
    const formId: string = (want.parameters?.[formInfo.FormParam.IDENTITY_KEY] as string) ?? '';
    if (formId.length > 0) {
      WidgetFeed.added(this.context, formId);
    }
    return WidgetFeed.binding(this.context);
  }

  onUpdateForm(formId: string): void {
    WidgetFeed.refresh(this.context);
  }

  onFormEvent(formId: string, message: string): void {
    let parsed: CardMessage = {};
    try {
      parsed = JSON.parse(message) as CardMessage;
    } catch (e) {
      return;
    }
    hilog.info(0x0001, 'WidgetAbility', 'event %{public}s %{public}s', parsed.op ?? '', parsed.id ?? '');
    if (parsed.op === 'dismiss' && parsed.id !== undefined) {
      WidgetFeed.close(this.context, parsed.id, 'dismissed');
    } else if (parsed.op === 'refresh') {
      WidgetFeed.refresh(this.context);
    }
  }

  onRemoveForm(formId: string): void {
    WidgetFeed.removed(this.context, formId);
  }

  onAcquireFormState(want: Want): formInfo.FormState {
    return formInfo.FormState.READY;
  }
}

import { common, Want } from '@kit.AbilityKit';
import { call } from '@kit.TelephonyKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Suggestion } from '../model/Night';
import { CalendarService } from '../services/CalendarService';
import { WidgetFeed } from '../services/actions/WidgetFeed';

const TAG: string = 'WidgetActions';
const SEARCH_URL: string = 'https://duckduckgo.com/?q=';

export interface WidgetOp {
  op: string;
  id: string;
}

interface OpParams {
  op?: string;
  id?: string;
}

/** The op a widget button sent, from want.parameters (directly, or as the `params` JSON string). */
export function widgetOpOf(want: Want): WidgetOp | undefined {
  const parameters: Record<string, Object> | undefined = want.parameters as Record<string, Object> | undefined;
  if (parameters === undefined) {
    return undefined;
  }
  let p: OpParams = {};
  const raw: Object | undefined = parameters['params'];
  if (typeof raw === 'string') {
    try {
      p = JSON.parse(raw) as OpParams;
    } catch (e) {
      p = {};
    }
  } else {
    p = { op: parameters['op'] as string | undefined, id: parameters['id'] as string | undefined };
  }
  if (p.op === undefined || p.op === 'open') {
    return undefined;
  }
  return { op: p.op, id: p.id ?? '' };
}

/**
 * Does what a widget button asked for, then closes the app so the person is back where they
 * were. Returns false when the app should stay open (nothing to do, or it failed).
 */
export async function runWidgetOp(context: common.UIAbilityContext, op: WidgetOp): Promise<boolean> {
  const s: Suggestion | undefined = WidgetFeed.find(context, op.id);
  if (s === undefined) {
    hilog.warn(0x0001, TAG, 'no suggestion %{public}s', op.id);
    return false;
  }
  try {
    if (op.op === 'calendar') {
      await new CalendarService().addEvent(context, {
        title: s.title, start: s.start, end: s.end, location: s.place, summary: s.why
      });
      await WidgetFeed.close(context, s.id, 'done');
      try {
        await context.startAbility({ bundleName: 'com.huawei.hmos.calendar', abilityName: 'MainAbility' });
      } catch (e) {
        hilog.warn(0x0001, TAG, 'calendar app did not open: %{public}s', JSON.stringify(e));
      }
      return true;
    }
    if (op.op === 'look') {
      const url: string = SEARCH_URL + encodeURIComponent(s.searchQuery);
      try {
        await context.startAbility({
          bundleName: 'com.huawei.hmos.browser', abilityName: 'MainAbility',
          action: 'ohos.want.action.viewData', uri: url
        });
      } catch (e) {
        await context.openLink(url, { appLinkingOnly: false });
      }
      return true;
    }
    if (op.op === 'call') {
      await WidgetFeed.close(context, s.id, 'done');
      try {
        await call.makeCall(s.callNumber);
      } catch (e) {
        hilog.warn(0x0001, TAG, 'makeCall failed: %{public}s; opening the Phone app', JSON.stringify(e));
        await context.startAbility({ bundleName: 'com.ohos.contacts', abilityName: 'com.ohos.contacts.MainAbility' });
      }
      return true;
    }
  } catch (e) {
    hilog.error(0x0001, TAG, '%{public}s failed: %{public}s', op.op, JSON.stringify(e));
  }
  return false;
}

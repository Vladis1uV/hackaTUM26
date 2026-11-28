import { common, wantAgent, WantAgent } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { notificationManager } from '@kit.NotificationKit';
import { DigestReport } from '../DigestService';
import {
  buildDigestNotice,
  DigestNotice,
  DigestNotifyResult,
  NOTHING_PROCESSED,
  NOTIFICATIONS_NOT_ALLOWED,
  statusForPublishError
} from './DigestNotice';

/** One fixed id, so a new digest replaces the previous notification instead of piling up. */
const DIGEST_NOTIFICATION_ID: number = 2001;
const WANT_AGENT_REQUEST_CODE: number = 2001;
const MAIN_ABILITY: string = 'EntryAbility';

/**
 * Tells the user that a digest run has finished, with one system notification that opens
 * the app. Nothing here throws: the caller gets a status and a sentence it can show.
 */
export class DigestNotifier {
  /**
   * Publishes the notification for a finished run. Does not ask the user for anything; when
   * notifications are switched off it returns `notAllowed`.
   */
  async notify(context: common.Context, report: DigestReport): Promise<DigestNotifyResult> {
    const notice: DigestNotice | undefined = buildDigestNotice(report);
    if (notice === undefined) {
      return NOTHING_PROCESSED;
    }
    try {
      const enabled: boolean = await notificationManager.isNotificationEnabled();
      if (!enabled) {
        return NOTIFICATIONS_NOT_ALLOWED;
      }
      const openAppInfo: wantAgent.WantAgentInfo = {
        wants: [
          {
            bundleName: context.applicationInfo.name,
            abilityName: MAIN_ABILITY
          }
        ],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: WANT_AGENT_REQUEST_CODE,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      };
      const openApp: WantAgent = await wantAgent.getWantAgent(openAppInfo);
      const request: notificationManager.NotificationRequest = {
        id: DIGEST_NOTIFICATION_ID,
        notificationSlotType: notificationManager.SlotType.SERVICE_INFORMATION,
        content: {
          notificationContentType: notificationManager.ContentType.NOTIFICATION_CONTENT_BASIC_TEXT,
          normal: {
            title: notice.title,
            text: notice.text
          }
        },
        wantAgent: openApp,
        tapDismissed: true
      };
      await notificationManager.publish(request);
      return { status: 'published', message: notice.text };
    } catch (e) {
      const code: number | undefined = (e as BusinessError).code;
      if (typeof code !== 'number') {
        return { status: 'failed', message: 'The digest notification could not be sent.' };
      }
      if (statusForPublishError(code) === 'notAllowed') {
        return NOTIFICATIONS_NOT_ALLOWED;
      }
      return { status: 'failed', message: `The digest notification could not be sent (error ${code}).` };
    }
  }

  /**
   * Shows the system dialog that asks the user to allow notifications, if they have not
   * decided yet. Returns whether notifications are allowed afterwards.
   */
  async requestPermission(context: common.UIAbilityContext): Promise<boolean> {
    try {
      if (await notificationManager.isNotificationEnabled()) {
        return true;
      }
      await notificationManager.requestEnableNotification(context);
      return await notificationManager.isNotificationEnabled();
    } catch (e) {
      // The user declined, or the dialog could not be shown; either way the answer is no.
      return false;
    }
  }
}

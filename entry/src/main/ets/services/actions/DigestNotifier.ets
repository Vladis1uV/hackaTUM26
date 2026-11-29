import { common, wantAgent, WantAgent } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { notificationManager } from '@kit.NotificationKit';
import { DigestReport } from '../DigestService';
import { OPEN_MORNING, OPEN_SCREEN_PARAM } from '../../model/Launch';
import {
  buildDigestNotice,
  DigestNotice,
  DigestNotifyResult,
  NOTHING_PROCESSED,
  NOTIFICATION_SLOT_DISABLED,
  NOTIFICATIONS_NOT_ALLOWED,
  resultForPublishError
} from './DigestNotice';

/** One fixed id, so a new digest replaces the previous notification instead of piling up. */
const DIGEST_NOTIFICATION_ID: number = 2001;
const WANT_AGENT_REQUEST_CODE: number = 2001;
const MAIN_ABILITY: string = 'EntryAbility';
/** The category the digest notification is published in. */
const DIGEST_SLOT: notificationManager.SlotType = notificationManager.SlotType.SERVICE_INFORMATION;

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
      // The tap opens the app on the Morning screen (see model/Launch.ets).
      const openMorning: Record<string, Object> = {};
      openMorning[OPEN_SCREEN_PARAM] = OPEN_MORNING;
      const openAppInfo: wantAgent.WantAgentInfo = {
        wants: [
          {
            bundleName: context.applicationInfo.name,
            abilityName: MAIN_ABILITY,
            parameters: openMorning
          }
        ],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: WANT_AGENT_REQUEST_CODE,
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      };
      const openApp: WantAgent = await wantAgent.getWantAgent(openAppInfo);
      const request: notificationManager.NotificationRequest = {
        id: DIGEST_NOTIFICATION_ID,
        notificationSlotType: DIGEST_SLOT,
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
      const rawCode: number | undefined = (e as BusinessError).code;
      const code: number | undefined = typeof rawCode === 'number' ? rawCode : undefined;
      const slotEnabled: boolean | undefined =
        code === NOTIFICATION_SLOT_DISABLED ? await this.digestSlotEnabled() : undefined;
      return resultForPublishError(code, slotEnabled);
    }
  }

  /**
   * Whether the user has the digest's notification category switched on. Undefined when the
   * category does not exist or cannot be read, so a missing category is never reported as
   * the user's choice.
   */
  private async digestSlotEnabled(): Promise<boolean | undefined> {
    try {
      const slot: notificationManager.NotificationSlot = await notificationManager.getSlot(DIGEST_SLOT);
      return slot.enabled;
    } catch (e) {
      return undefined;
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

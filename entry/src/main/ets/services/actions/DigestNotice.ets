import { DigestReport } from '../DigestService';

/** The words of the notification that tells the user a digest run has finished. */
export interface DigestNotice {
  title: string;
  text: string;
}

/** What happened when the app tried to tell the user about a finished digest run. */
export type DigestNotifyStatus = 'published' | 'nothing' | 'notAllowed' | 'failed';

export interface DigestNotifyResult {
  status: DigestNotifyStatus;
  /** A sentence fit to show to the user as it is. */
  message: string;
}

/** Notification Kit error codes that mean the user has notifications switched off for this app. */
const NOTIFICATION_DISABLED: number = 1600004;
const NOTIFICATION_NOT_PERMITTED: number = 1600020;
/** "Notification slot disabled": the category is switched off, or it does not exist. */
export const NOTIFICATION_SLOT_DISABLED: number = 1600005;

/** A count from a report as a whole number that is never negative. */
function wholeCount(value: number): number {
  if (!Number.isFinite(value) || value <= 0) {
    return 0;
  }
  return Math.floor(value);
}

function savedItems(count: number): string {
  return count === 1 ? '1 saved item' : `${count} saved items`;
}

/**
 * Builds the notification text for a digest run. Returns undefined when the run processed
 * nothing, because then there is nothing to tell the user.
 *
 * A report whose counts do not add up is not trusted item by item: the understood and
 * failed counts are limited to the number of processed items.
 */
export function buildDigestNotice(report: DigestReport): DigestNotice | undefined {
  const processed: number = wholeCount(report.processed);
  if (processed === 0) {
    return undefined;
  }
  const understood: number = Math.min(wholeCount(report.understood), processed);
  const failed: number = Math.min(wholeCount(report.failed), processed - understood);

  let text: string;
  if (understood === processed) {
    text = `Looked at ${savedItems(processed)}: all understood.`;
  } else if (understood === 0) {
    text = `Looked at ${savedItems(processed)}: none understood. They stay in the inbox for the next run.`;
  } else {
    text = `Looked at ${savedItems(processed)}: ${understood} understood, ${failed} not understood.`;
  }
  return { title: 'Your digest is ready', text: text };
}

export const NOTHING_PROCESSED: DigestNotifyResult = {
  status: 'nothing',
  message: 'Nothing was processed, so no notification was sent.'
};

export const NOTIFICATIONS_NOT_ALLOWED: DigestNotifyResult = {
  status: 'notAllowed',
  message: 'Notifications are switched off for this app, so the digest was not announced.'
};

export const NOTIFICATION_KIND_NOT_ALLOWED: DigestNotifyResult = {
  status: 'notAllowed',
  message: 'Service notifications are switched off for this app, so the digest was not announced.'
};

/**
 * Turns a failed publish into what the caller is told.
 *
 * `code` is the Notification Kit error code, or undefined when the error carried none.
 * `slotEnabled` matters only for NOTIFICATION_SLOT_DISABLED: that code is documented for two
 * causes, a category the user switched off and a category that does not exist. Only the
 * first is the user's decision, so the caller looks the category up and passes what it
 * found: false when the category exists and is switched off, true when it is on, and
 * undefined when it is missing or could not be read.
 */
export function resultForPublishError(code: number | undefined, slotEnabled: boolean | undefined): DigestNotifyResult {
  if (code === undefined) {
    return { status: 'failed', message: 'The digest notification could not be sent.' };
  }
  if (code === NOTIFICATION_DISABLED || code === NOTIFICATION_NOT_PERMITTED) {
    return NOTIFICATIONS_NOT_ALLOWED;
  }
  if (code === NOTIFICATION_SLOT_DISABLED && slotEnabled === false) {
    return NOTIFICATION_KIND_NOT_ALLOWED;
  }
  return { status: 'failed', message: `The digest notification could not be sent (error ${code}).` };
}

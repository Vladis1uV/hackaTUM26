import { calendarManager } from '@kit.CalendarKit';
import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { localDateTimeToMillis } from '../model/Capture';

const DEFAULT_DURATION_MS: number = 2 * 60 * 60 * 1000;
const REMINDER_MINUTES_BEFORE: number = 120;

/** What an event needs. Dates are local `YYYY-MM-DDTHH:MM`; an empty end means two hours. */
export interface CalendarEntry {
  title: string;
  start: string;
  end: string;
  location: string;
  summary: string;
}

/**
 * Puts an accepted suggestion into the system calendar. Agent reminders are closed to
 * ordinary apps on phones, so the calendar event carries the reminder.
 */
export class CalendarService {
  async addEvent(context: common.UIAbilityContext, suggestion: CalendarEntry): Promise<number> {
    const start: number = localDateTimeToMillis(suggestion.start);
    if (start < 0) {
      throw new Error('This suggestion has no usable date.');
    }
    const parsedEnd: number = localDateTimeToMillis(suggestion.end);
    const end: number = parsedEnd > start ? parsedEnd : start + DEFAULT_DURATION_MS;

    const permissions: Permissions[] = ['ohos.permission.READ_CALENDAR', 'ohos.permission.WRITE_CALENDAR'];
    const grant = await abilityAccessCtrl.createAtManager().requestPermissionsFromUser(context, permissions);
    for (let i = 0; i < grant.authResults.length; i++) {
      if (grant.authResults[i] !== 0) {
        throw new Error('Calendar access was not granted.');
      }
    }

    const manager: calendarManager.CalendarManager = calendarManager.getCalendarManager(context);
    const calendar: calendarManager.Calendar = await manager.getCalendar();
    const event: calendarManager.Event = {
      type: calendarManager.EventType.NORMAL,
      title: suggestion.title.length > 0 ? suggestion.title : 'Saved item',
      description: suggestion.summary,
      startTime: start,
      endTime: end,
      reminderTime: [REMINDER_MINUTES_BEFORE]
    };
    if (suggestion.location.length > 0) {
      event.location = { location: suggestion.location };
    }
    return await calendar.addEvent(event);
  }
}

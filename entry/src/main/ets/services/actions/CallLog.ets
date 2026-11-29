import { common } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { CallerStats, CallRecord } from '../../model/Calls';
import { CallInsert, CallRow, DEMO_CALL_MARKER, demoCalls, missedCallNow, recentRecords, recordOf, stats } from './CallRules';
import { countMarkedRows, deleteMarkedRows, grantCallLog, insertCallRows, queryCallRows } from './CallLogSystem';

const TAG: string = 'CallLog';

/**
 * The system call log (T-601): the last days of calls as `CallRecord`s, per-caller stats, and
 * the demo month of calls that Demo setup writes and removes. System build only; the first use
 * grants the app the two call-log permissions. Every method throws an Error fit to show.
 */
export class CallLog {
  private readonly context: common.UIAbilityContext;

  constructor(context: common.UIAbilityContext) {
    this.context = context;
  }

  /** The calls of the last `days` days, newest first. Rows with unknown values are skipped and logged. */
  async recent(days: number, now: number = Date.now()): Promise<CallRecord[]> {
    await grantCallLog(this.context);
    const rows: CallRow[] = await queryCallRows(this.context) as CallRow[];
    const records: CallRecord[] = [];
    let skipped: number = 0;
    for (const row of rows) {
      const record: CallRecord | undefined = recordOf(row);
      if (record === undefined) {
        skipped++;
      } else {
        records.push(record);
      }
    }
    if (skipped > 0) {
      hilog.warn(0x0001, TAG, 'skipped %{public}d call log rows with unknown values', skipped);
    }
    return recentRecords(records, now, days);
  }

  /** Per-caller stats of the given records (see CallRules.stats). */
  stats(records: CallRecord[]): CallerStats[] {
    return stats(records);
  }

  /** Writes the demo month of calls; an earlier copy is removed first, so it never doubles. Returns the demo rows now in the log. */
  async seedDemo(now: number = Date.now()): Promise<number> {
    await grantCallLog(this.context);
    await deleteMarkedRows(this.context, DEMO_CALL_MARKER);
    const rows: CallInsert[] = demoCalls(now);
    await insertCallRows(this.context, rows);
    // What is in the log now, so a doubling would show in the number.
    return await countMarkedRows(this.context, DEMO_CALL_MARKER) as number;
  }

  /** Writes one missed call from the brother, now; it is demo data like the month. Returns 1 when written. */
  async addMissedCall(now: number = Date.now()): Promise<number> {
    await grantCallLog(this.context);
    return await insertCallRows(this.context, [missedCallNow(now)]) as number;
  }

  /** Deletes exactly the rows Demo setup wrote (marked in `extra1`). Returns how many. */
  async removeDemo(): Promise<number> {
    await grantCallLog(this.context);
    return await deleteMarkedRows(this.context, DEMO_CALL_MARKER) as number;
  }
}

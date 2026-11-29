// @ts-nocheck
// The system call log through DataShare, and the permission self-grant. Both are system APIs
// that the public SDK does not declare, so this one file is untyped (T-601 allows it); every
// value leaves it as a plain object of CallRules.ets. Verified on the Pura 90 emulator as a
// system app at system_core (orchestration/PLATFORM_FACTS.md, "The app can write the call log").
import dataShare from '@ohos.data.dataShare';
import dataSharePredicates from '@ohos.data.dataSharePredicates';
import abilityAccessCtrl from '@ohos.abilityAccessCtrl';

const PROVIDER = 'datashare:///com.ohos.calllogability';
const TABLE = 'datashare:///com.ohos.calllogability/calls/calllog';
const COLUMNS = ['id', 'phone_number', 'display_name', 'begin_time', 'answer_state', 'call_direction',
  'talk_duration', 'extra1'];
const PERMISSIONS = ['ohos.permission.READ_CALL_LOG', 'ohos.permission.WRITE_CALL_LOG'];
/** PERMISSION_USER_FIXED: granted for good, as if the user had allowed it. */
const GRANT_FLAG = 2;

/** Grants the two call-log permissions to the app itself. Throws with a message fit to show. */
export async function grantCallLog(context) {
  const manager = abilityAccessCtrl.createAtManager();
  const token = context.applicationInfo.accessTokenId;
  for (const permission of PERMISSIONS) {
    if (manager.checkAccessTokenSync(token, permission) === 0) {
      continue;
    }
    try {
      await manager.grantUserGrantedPermission(token, permission, GRANT_FLAG);
    } catch (e) {
      throw new Error(`The app could not get access to the call log (${e?.code ?? e?.message ?? e}). ` +
        'It needs the system build signed at system_core (scripts/system-run.mjs).');
    }
  }
}

/** Grants the given user-granted permissions to the app itself (system_core). Throws when it cannot. */
export async function grantSelf(context, permissions) {
  const manager = abilityAccessCtrl.createAtManager();
  const token = context.applicationInfo.accessTokenId;
  for (const permission of permissions) {
    if (manager.checkAccessTokenSync(token, permission) === 0) {
      continue;
    }
    await manager.grantUserGrantedPermission(token, permission, GRANT_FLAG);
  }
}

async function helperOf(context) {
  return dataShare.createDataShareHelper(context, PROVIDER);
}

function text(set, column) {
  const index = set.getColumnIndex(column);
  return index < 0 ? '' : (set.getString(index) ?? '');
}

function number(set, column) {
  const index = set.getColumnIndex(column);
  return index < 0 ? -1 : Number(set.getLong(index));
}

/** All rows of the call log as CallRow objects. */
export async function queryCallRows(context) {
  const helper = await helperOf(context);
  try {
    const predicates = new dataSharePredicates.DataSharePredicates();
    predicates.orderByDesc('begin_time');
    const set = await helper.query(TABLE, predicates, COLUMNS);
    const rows = [];
    try {
      if (set.goToFirstRow()) {
        do {
          rows.push({
            id: text(set, 'id'),
            phoneNumber: text(set, 'phone_number'),
            displayName: text(set, 'display_name'),
            beginTime: number(set, 'begin_time'),
            answerState: number(set, 'answer_state'),
            callDirection: number(set, 'call_direction'),
            talkDuration: number(set, 'talk_duration'),
            extra1: text(set, 'extra1')
          });
        } while (set.goToNextRow());
      }
    } finally {
      set.close();
    }
    return rows;
  } finally {
    helper.release?.();
  }
}

/** Writes the rows (CallInsert objects); returns how many were written. */
export async function insertCallRows(context, inserts) {
  const helper = await helperOf(context);
  try {
    let written = 0;
    for (const row of inserts) {
      const id = await helper.insert(TABLE, {
        phone_number: row.phoneNumber,
        display_name: row.displayName,
        call_direction: row.callDirection,
        answer_state: row.answerState,
        begin_time: row.beginTime,
        end_time: row.endTime,
        ring_duration: row.ringDuration,
        talk_duration: row.talkDuration,
        extra1: row.extra1
      });
      if (id >= 0) {
        written++;
      }
    }
    return written;
  } finally {
    helper.release?.();
  }
}

function markedPredicates(marker) {
  const predicates = new dataSharePredicates.DataSharePredicates();
  predicates.equalTo('extra1', marker);
  return predicates;
}

async function countMarked(helper, marker) {
  const set = await helper.query(TABLE, markedPredicates(marker), ['id']);
  try {
    return set.rowCount;
  } finally {
    set.close();
  }
}

/** How many rows carry `marker` in `extra1`. */
export async function countMarkedRows(context, marker) {
  const helper = await helperOf(context);
  try {
    return await countMarked(helper, marker);
  } finally {
    helper.release?.();
  }
}

/**
 * Deletes the rows whose `extra1` is `marker` and returns how many went. The provider's own
 * answer to delete is not a count on the emulator, so the rows are counted before and after.
 */
export async function deleteMarkedRows(context, marker) {
  const helper = await helperOf(context);
  try {
    const before = await countMarked(helper, marker);
    if (before === 0) {
      return 0;
    }
    await helper.delete(TABLE, markedPredicates(marker));
    return before - await countMarked(helper, marker);
  } finally {
    helper.release?.();
  }
}

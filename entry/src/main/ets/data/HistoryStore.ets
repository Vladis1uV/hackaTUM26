import { hilog } from '@kit.PerformanceAnalysisKit';
import { HistoryText } from '../model/History';
import { InboxFiles, ListLoad, loadListFile } from './InboxRecovery';
import { readHistoryText, withinHistory } from './HistoryRules';
import { fileNameOf, SandboxFiles, writeAtomically } from './SandboxFile';

const TAG: string = 'HistoryStore';
const FILE_NAME: string = 'history.json';

/**
 * Keeps the stored part of the 30-day history (the demo month) in `history.json`, by the same
 * rules as `CaptureStore`: `load()` never throws, an unreadable file is set aside and never
 * overwritten, `save()` is atomic. The person's own history is their read captures; see
 * `historyBefore` in HistoryRules.ets.
 */
export class HistoryStore {
  private readonly path: string;
  private readonly files: InboxFiles = new SandboxFiles();
  /** True while an unreadable file is still in place; saving would destroy it. */
  private stuck: boolean = false;

  constructor(filesDir: string) {
    this.path = `${filesDir}/${FILE_NAME}`;
  }

  load(): HistoryText[] {
    const loaded: ListLoad<HistoryText> = loadListFile<HistoryText>(this.files, this.path, Date.now(), readHistoryText);
    this.stuck = loaded.state === 'stuck';
    if (loaded.state === 'setAside') {
      hilog.error(0x0001, TAG, 'history could not be read (%{public}s); kept as %{public}s, starting empty',
        loaded.problem, fileNameOf(loaded.setAsideTo));
    } else if (loaded.state === 'stuck') {
      hilog.error(0x0001, TAG, 'history could not be read (%{public}s) and could not be set aside; saving is refused',
        loaded.problem);
    } else if (loaded.dropped > 0) {
      hilog.warn(0x0001, TAG, 'dropped %{public}d unreadable history entries', loaded.dropped);
    }
    return loaded.entries;
  }

  /** Writes the entries of the last 30 days; older ones are dropped. Throws when it cannot. */
  save(entries: HistoryText[], now: number): void {
    if (this.stuck) {
      throw new Error('The saved history could not be read or moved out of the way, so nothing was saved over it.');
    }
    writeAtomically(this.path, JSON.stringify(withinHistory(entries, now)));
  }
}

import { hilog } from '@kit.PerformanceAnalysisKit';
import { Item } from '../model/Item';
import { InboxFiles, ListLoad, loadListFile } from './InboxRecovery';
import { readItemsText } from './ItemValidation';
import { fileNameOf, SandboxFiles, writeAtomically } from './SandboxFile';

const TAG: string = 'ItemStore';
const FILE_NAME: string = 'items.json';

/** Keeps the tasks and plans as one JSON file in the app sandbox, like `CaptureStore`. */
export class ItemStore {
  private readonly path: string;
  private readonly files: InboxFiles = new SandboxFiles();
  /** True while an unreadable file is still in place; saving would destroy it. */
  private stuck: boolean = false;
  /** True when the last `load()` found no file at all: the app runs for the first time. */
  private missing: boolean = false;

  constructor(filesDir: string) {
    this.path = `${filesDir}/${FILE_NAME}`;
  }

  /**
   * Never throws. A file that exists but cannot be read is renamed to
   * `items.json.corrupt-<time>` and the list starts empty, so the next save writes a new file
   * next to the old one instead of over it.
   */
  load(): Item[] {
    const loaded: ListLoad<Item> = loadListFile<Item>(this.files, this.path, Date.now(), readItemsText);
    this.stuck = loaded.state === 'stuck';
    this.missing = loaded.state === 'missing';
    if (loaded.state === 'setAside') {
      hilog.error(0x0001, TAG, 'items could not be read (%{public}s); kept as %{public}s, starting empty',
        loaded.problem, fileNameOf(loaded.setAsideTo));
    } else if (loaded.state === 'stuck') {
      hilog.error(0x0001, TAG, 'items could not be read (%{public}s) and could not be set aside; saving is refused',
        loaded.problem);
    } else if (loaded.dropped > 0) {
      hilog.warn(0x0001, TAG, 'dropped %{public}d unreadable items', loaded.dropped);
    }
    return loaded.entries;
  }

  /** True when the last `load()` found no `items.json`, so nothing was ever saved. */
  isFirstStart(): boolean {
    return this.missing;
  }

  /**
   * Writes all items atomically. Refuses to write while an unreadable file is still in place,
   * so that file is kept.
   */
  save(items: Item[]): void {
    if (this.stuck) {
      throw new Error('The saved tasks and plans could not be read or moved out of the way, so nothing was saved over them.');
    }
    writeAtomically(this.path, JSON.stringify(items));
  }
}

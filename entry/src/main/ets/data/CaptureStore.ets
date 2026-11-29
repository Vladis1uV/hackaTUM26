import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { InboxFiles, InboxLoad, loadInbox } from './InboxRecovery';
import { fileNameOf, SandboxFiles, writeAtomically } from './SandboxFile';

const TAG: string = 'CaptureStore';
const FILE_NAME: string = 'captures.json';

/** Keeps the inbox as one JSON file in the app sandbox. */
export class CaptureStore {
  private readonly path: string;
  private readonly files: InboxFiles = new SandboxFiles();
  /** True while an unreadable inbox is still in place; saving would destroy it. */
  private stuck: boolean = false;

  constructor(filesDir: string) {
    this.path = `${filesDir}/${FILE_NAME}`;
  }

  /**
   * Never throws. A file that exists but cannot be read is renamed to
   * `captures.json.corrupt-<time>` and the inbox starts empty, so the next save writes a new
   * file next to the old one instead of over it (see InboxRecovery).
   */
  load(): Capture[] {
    const loaded: InboxLoad = loadInbox(this.files, this.path, Date.now());
    this.stuck = loaded.state === 'stuck';
    if (loaded.state === 'setAside') {
      hilog.error(0x0001, TAG, 'inbox could not be read (%{public}s); kept as %{public}s, starting empty',
        loaded.problem, fileNameOf(loaded.setAsideTo));
    } else if (loaded.state === 'stuck') {
      hilog.error(0x0001, TAG, 'inbox could not be read (%{public}s) and could not be set aside; saving is refused',
        loaded.problem);
    } else if (loaded.dropped > 0) {
      hilog.warn(0x0001, TAG, 'dropped %{public}d unreadable inbox entries', loaded.dropped);
    }
    return loaded.captures;
  }

  /**
   * Writes the whole inbox atomically (see `writeAtomically`), so a failed save leaves the
   * previous inbox intact.
   *
   * Refuses to write while an unreadable inbox is still in place (the last `load()` could
   * neither read it nor rename it aside): throwing keeps that file, which may be the only
   * copy of what the user saved.
   */
  save(captures: Capture[]): void {
    if (this.stuck) {
      throw new Error('The saved inbox could not be read or moved out of the way, so nothing was saved over it.');
    }
    writeAtomically(this.path, JSON.stringify(captures));
  }
}

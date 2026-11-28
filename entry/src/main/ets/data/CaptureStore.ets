import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { InboxFiles, InboxLoad, loadInbox } from './InboxRecovery';

const TAG: string = 'CaptureStore';
const FILE_NAME: string = 'captures.json';

/** The file operations of the inbox, on the app sandbox. */
class SandboxFiles implements InboxFiles {
  exists(path: string): boolean {
    return fileIo.accessSync(path);
  }

  readText(path: string): string {
    return fileIo.readTextSync(path);
  }

  rename(from: string, to: string): void {
    fileIo.renameSync(from, to);
  }
}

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
        loaded.problem, this.fileNameOf(loaded.setAsideTo));
    } else if (loaded.state === 'stuck') {
      hilog.error(0x0001, TAG, 'inbox could not be read (%{public}s) and could not be set aside; saving is refused',
        loaded.problem);
    } else if (loaded.dropped > 0) {
      hilog.warn(0x0001, TAG, 'dropped %{public}d unreadable inbox entries', loaded.dropped);
    }
    return loaded.captures;
  }

  /** The log gets the file name only, not the sandbox path. */
  private fileNameOf(path: string): string {
    return path.substring(path.lastIndexOf('/') + 1);
  }

  /**
   * Writes the whole inbox to a temporary file, checks that every byte was written,
   * flushes it, then renames it over the real file. A failed, short or interrupted save
   * therefore leaves the previous inbox intact.
   *
   * Refuses to write while an unreadable inbox is still in place (the last `load()` could
   * neither read it nor rename it aside): throwing keeps that file, which may be the only
   * copy of what the user saved.
   */
  save(captures: Capture[]): void {
    if (this.stuck) {
      throw new Error('The saved inbox could not be read or moved out of the way, so nothing was saved over it.');
    }
    const tempPath: string = `${this.path}.tmp`;
    const file: fileIo.File = fileIo.openSync(tempPath,
      fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      this.writeFully(file.fd, JSON.stringify(captures));
      fileIo.fsyncSync(file.fd);
    } catch (e) {
      fileIo.closeSync(file);
      this.removeQuietly(tempPath);
      throw e as Error;
    }
    fileIo.closeSync(file);
    fileIo.renameSync(tempPath, this.path);
  }

  /**
   * writeSync may write fewer bytes than asked without throwing. Keep writing until the
   * whole snapshot is on disk, and fail rather than let a truncated file replace the inbox.
   */
  private writeFully(fd: number, text: string): void {
    const encoded: Uint8Array = util.TextEncoder.create('utf-8').encodeInto(text);
    const bytes: ArrayBuffer = encoded.buffer.slice(encoded.byteOffset, encoded.byteOffset + encoded.byteLength);
    let offset: number = 0;
    while (offset < bytes.byteLength) {
      const written: number = fileIo.writeSync(fd, bytes.slice(offset));
      if (written <= 0) {
        throw new Error(`Inbox write stopped after ${offset} of ${bytes.byteLength} bytes.`);
      }
      offset += written;
    }
  }

  private removeQuietly(path: string): void {
    try {
      fileIo.unlinkSync(path);
    } catch (e) {
      hilog.warn(0x0001, TAG, 'could not remove temp file: %{public}s', JSON.stringify(e));
    }
  }
}

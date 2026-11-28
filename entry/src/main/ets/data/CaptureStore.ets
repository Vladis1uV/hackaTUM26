import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';
import { CaptureReadResult, readCaptures } from './CaptureValidation';

const TAG: string = 'CaptureStore';
const FILE_NAME: string = 'captures.json';

/** Keeps the inbox as one JSON file in the app sandbox. */
export class CaptureStore {
  private readonly path: string;

  constructor(filesDir: string) {
    this.path = `${filesDir}/${FILE_NAME}`;
  }

  load(): Capture[] {
    try {
      if (!fileIo.accessSync(this.path)) {
        return [];
      }
      const text: string = fileIo.readTextSync(this.path);
      if (text.length === 0) {
        return [];
      }
      return this.validated(JSON.parse(text) as Object | null);
    } catch (e) {
      // A corrupt file must not block the app; start with an empty inbox.
      hilog.error(0x0001, TAG, 'load failed: %{public}s', JSON.stringify(e));
      return [];
    }
  }

  /** Keeps the usable records (see CaptureValidation) and logs what was left out. */
  private validated(parsed: Object | null): Capture[] {
    const result: CaptureReadResult = readCaptures(parsed);
    if (!result.isList) {
      hilog.error(0x0001, TAG, 'inbox file does not hold a list; starting empty');
    } else if (result.dropped > 0) {
      hilog.warn(0x0001, TAG, 'dropped %{public}d unreadable inbox entries', result.dropped);
    }
    return result.captures;
  }

  /**
   * Writes the whole inbox to a temporary file, checks that every byte was written,
   * flushes it, then renames it over the real file. A failed, short or interrupted save
   * therefore leaves the previous inbox intact.
   */
  save(captures: Capture[]): void {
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

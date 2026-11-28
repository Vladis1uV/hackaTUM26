import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture } from '../model/Capture';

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
      return JSON.parse(text) as Capture[];
    } catch (e) {
      // A corrupt file must not block the app; start with an empty inbox.
      hilog.error(0x0001, TAG, 'load failed: %{public}s', JSON.stringify(e));
      return [];
    }
  }

  /**
   * Writes the whole inbox to a temporary file, flushes it, then renames it over the
   * real file. A failed or interrupted save therefore leaves the previous inbox intact.
   */
  save(captures: Capture[]): void {
    const tempPath: string = `${this.path}.tmp`;
    const file: fileIo.File = fileIo.openSync(tempPath,
      fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, JSON.stringify(captures));
      fileIo.fsyncSync(file.fd);
    } catch (e) {
      fileIo.closeSync(file);
      this.removeQuietly(tempPath);
      throw e as Error;
    }
    fileIo.closeSync(file);
    fileIo.renameSync(tempPath, this.path);
  }

  private removeQuietly(path: string): void {
    try {
      fileIo.unlinkSync(path);
    } catch (e) {
      hilog.warn(0x0001, TAG, 'could not remove temp file: %{public}s', JSON.stringify(e));
    }
  }
}

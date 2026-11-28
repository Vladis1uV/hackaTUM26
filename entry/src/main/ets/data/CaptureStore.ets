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

  save(captures: Capture[]): void {
    const file: fileIo.File = fileIo.openSync(this.path,
      fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, JSON.stringify(captures));
    } finally {
      fileIo.closeSync(file);
    }
  }
}

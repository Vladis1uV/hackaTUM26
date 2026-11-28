import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Capture, CaptureSource, CaptureStatus, Suggestion } from '../model/Capture';

const TAG: string = 'CaptureStore';
const FILE_NAME: string = 'captures.json';
const SOURCES: CaptureSource[] = ['photo', 'note'];
const STATUSES: CaptureStatus[] = ['new', 'digested', 'failed', 'added', 'dismissed'];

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

  /**
   * JSON that parses is not necessarily an inbox: the file may hold null, an object, or an
   * array with broken entries. Keep the records that are usable and drop the rest, so one
   * bad entry neither crashes the digest nor costs the whole inbox.
   */
  private validated(parsed: Object | null): Capture[] {
    if (!Array.isArray(parsed)) {
      hilog.error(0x0001, TAG, 'inbox file does not hold a list; starting empty');
      return [];
    }
    const entries: (Capture | null)[] = parsed as (Capture | null)[];
    const captures: Capture[] = [];
    for (let i = 0; i < entries.length; i++) {
      const entry: Capture | null = entries[i];
      if (entry !== null && this.isCapture(entry)) {
        captures.push(this.withUsableSuggestion(entry));
      }
    }
    if (captures.length !== entries.length) {
      hilog.warn(0x0001, TAG, 'dropped %{public}d unreadable inbox entries', entries.length - captures.length);
    }
    return captures;
  }

  private isCapture(entry: Capture): boolean {
    if (typeof entry !== 'object' || Array.isArray(entry)) {
      return false;
    }
    return typeof entry.id === 'string' && entry.id.length > 0 &&
      typeof entry.createdAt === 'number' && Number.isFinite(entry.createdAt) &&
      typeof entry.text === 'string' &&
      SOURCES.includes(entry.source) && STATUSES.includes(entry.status);
  }

  /** A capture whose stored suggestion is unreadable goes back to the queue for the next digest. */
  private withUsableSuggestion(capture: Capture): Capture {
    const suggestion: Suggestion | undefined | null = capture.suggestion;
    if (suggestion === undefined) {
      return capture;
    }
    const usable: boolean = suggestion !== null && typeof suggestion === 'object' &&
      typeof suggestion.title === 'string' && typeof suggestion.start === 'string' &&
      typeof suggestion.end === 'string' && typeof suggestion.location === 'string' &&
      typeof suggestion.summary === 'string' && typeof suggestion.kind === 'string' &&
      typeof suggestion.actionable === 'boolean' && typeof suggestion.confidence === 'string';
    if (!usable) {
      capture.suggestion = undefined;
      capture.status = 'new';
    }
    return capture;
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

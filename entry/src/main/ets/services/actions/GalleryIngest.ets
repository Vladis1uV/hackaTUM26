import { Capture, CaptureSource } from '../../model/Capture';
import { Recognizer } from '../../model/Recognizer';
import { fileNameOf } from '../understanding/DemoImageTexts';

/**
 * Turns new gallery images into captures: the part of the gallery watcher that needs no Kit,
 * so it is covered by local unit tests. `GalleryWatcher` feeds it the uris of the gallery's
 * change events.
 */

/** Where new captures go. The page implements it with its inbox and `CaptureStore`. */
export interface CaptureSink {
  /** True when a capture from this gallery uri is already in the inbox. */
  hasImage(uri: string): boolean;
  /** Appends and saves one capture; false when it could not be saved. */
  add(capture: Capture): boolean;
}

/**
 * True when the inbox already has this image with its text (or reading it); a capture whose
 * reading failed does not count, so the image is tried again.
 */
export function hasReadImage(captures: Capture[], uri: string): boolean {
  return captures.some((c: Capture) => c.imageUri === uri && c.status !== 'failed');
}

/**
 * The inbox with `capture` merged in by image uri, against the latest contents: a failed record of
 * the same image is replaced (keeping its id and time), a read one is kept and nothing changes
 * (undefined). Both the Home page and the night run save through this, so neither overwrites the
 * other's newest captures.
 */
export function mergedCapture(latest: Capture[], capture: Capture): Capture[] | undefined {
  const uri: string | undefined = capture.imageUri;
  const index: number = uri === undefined ? -1 : latest.findIndex((c: Capture) => c.imageUri === uri);
  if (index < 0) {
    return latest.concat([capture]);
  }
  if (latest[index].status !== 'failed') {
    return undefined;
  }
  const next: Capture[] = latest.slice();
  capture.id = latest[index].id;
  capture.createdAt = latest[index].createdAt;
  next[index] = capture;
  return next;
}

/** What one batch of new images came to. */
export interface IngestResult {
  added: number;
  /** Uris already in the inbox or already being read. */
  skipped: number;
  /** Images in which a real recognizer found no text: nothing to remember, so no capture. */
  empty: number;
  /** Captures the sink could not save. */
  unsaved: number;
}

/**
 * A screenshot or a photo, by the file name: the public SDK does not say which an asset is.
 * System screenshots are named "Screenshot_…"; the demo's screenshots are the social posts.
 */
export function sourceOfImage(uri: string): CaptureSource {
  const name: string = fileNameOf(uri);
  return name.includes('screenshot') || name.startsWith('social-post') ? 'screenshot' : 'photo';
}

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : 'The image could not be read.';
}

export class GalleryIngest {
  /** Asked for every image, so a key saved after the watcher started is used at once. */
  private readonly recognizer: () => Recognizer;
  private readonly sink: CaptureSink;
  private readonly makeId: () => string;
  private readonly clock: () => number;
  /** Uris being read right now, so a repeated change event does not add one twice. */
  private readonly reading: Set<string> = new Set<string>();

  constructor(recognizer: () => Recognizer, sink: CaptureSink, makeId: () => string, clock: () => number) {
    this.recognizer = recognizer;
    this.sink = sink;
    this.makeId = makeId;
    this.clock = clock;
  }

  /**
   * Reads each new uri and adds a capture for it. Never throws. A recognition error still
   * makes a capture, with status `failed` and the message, as the night run expects.
   */
  async ingest(uris: string[]): Promise<IngestResult> {
    const result: IngestResult = { added: 0, skipped: 0, empty: 0, unsaved: 0 };
    for (const uri of uris) {
      if (uri.length === 0 || this.reading.has(uri) || this.sink.hasImage(uri)) {
        result.skipped++;
        continue;
      }
      this.reading.add(uri);
      try {
        const capture: Capture | undefined = await this.captureOf(uri);
        if (capture === undefined) {
          result.empty++;
        } else if (this.sink.hasImage(uri)) {
          // Another event added it while this one was reading.
          result.skipped++;
        } else if (this.sink.add(capture)) {
          result.added++;
        } else {
          result.unsaved++;
        }
      } catch (e) {
        result.unsaved++;
      } finally {
        this.reading.delete(uri);
      }
    }
    return result;
  }

  private async captureOf(uri: string): Promise<Capture | undefined> {
    const capture: Capture = {
      id: this.makeId(),
      createdAt: this.clock(),
      source: sourceOfImage(uri),
      text: '',
      status: 'new',
      imageUri: uri
    };
    const recognizer: Recognizer = this.recognizer();
    capture.recognitionSource = recognizer.source;
    try {
      capture.text = (await recognizer.recognize(uri)).trim();
      capture.status = 'read';
    } catch (e) {
      capture.status = 'failed';
      capture.error = errorMessage(e as Object);
      return capture;
    }
    return capture.text.length > 0 ? capture : undefined;
  }
}

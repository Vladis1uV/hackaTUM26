import { Capture } from '../../model/Capture';
import { CaptureStore } from '../../data/CaptureStore';
import { CaptureSink, hasReadImage, mergedCapture } from './GalleryIngest';

/** Adds captures straight to the inbox file, for a night run or an import without the Home page. */
export class StoreSink implements CaptureSink {
  private readonly store: CaptureStore;

  constructor(store: CaptureStore) {
    this.store = store;
  }

  hasImage(uri: string): boolean {
    return hasReadImage(this.store.load(), uri);
  }

  /** Reads the latest inbox right before saving, so a capture the Home page saved meanwhile stays. */
  add(capture: Capture): boolean {
    const next: Capture[] | undefined = mergedCapture(this.store.load(), capture);
    if (next === undefined) {
      return true;
    }
    try {
      this.store.save(next);
    } catch (e) {
      return false;
    }
    return true;
  }
}

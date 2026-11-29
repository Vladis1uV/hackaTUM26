import { Capture } from '../model/Capture';
import { Item } from '../model/Item';
import { CaptureStore } from '../data/CaptureStore';
import { ItemStore } from '../data/ItemStore';
import { NightStorage } from '../services/actions/NightService';

/**
 * The app's two stores, made once by the Today page and handed to the other screens, so
 * every screen writes through the same instances (each remembers whether its file could be
 * read). It is also the storage the night service saves to.
 */
export class AppStores implements NightStorage {
  readonly captures: CaptureStore;
  readonly items: ItemStore;

  constructor(filesDir: string) {
    this.captures = new CaptureStore(filesDir);
    this.items = new ItemStore(filesDir);
  }

  saveCaptures(captures: Capture[]): void {
    this.captures.save(captures);
  }

  saveItems(items: Item[]): void {
    this.items.save(items);
  }
}

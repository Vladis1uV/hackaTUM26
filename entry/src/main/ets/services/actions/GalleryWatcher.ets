import { abilityAccessCtrl, common, PermissionRequestResult, Permissions } from '@kit.AbilityKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { dataSharePredicates, preferences } from '@kit.ArkData';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { GalleryIngest, IngestResult } from './GalleryIngest';

const TAG: string = 'GalleryWatcher';
const READ_IMAGEVIDEO: Permissions = 'ohos.permission.READ_IMAGEVIDEO';

/** `watching`: registered. `denied`: no gallery permission. `failed`: registering failed. */
export type WatchStatus = 'watching' | 'denied' | 'failed';

/**
 * On the system build, notices new photos and screenshots in the gallery and hands their uris
 * to `GalleryIngest`, which reads them and adds captures. Works while the app runs in the
 * foreground. Only the system build has the gallery permission (see entry/hvigorfile.ts).
 */
export class GalleryWatcher {
  private readonly ingest: GalleryIngest;
  private readonly onIngested: (result: IngestResult) => void;
  private helper: photoAccessHelper.PhotoAccessHelper | undefined = undefined;
  private readonly listener: (data: photoAccessHelper.ChangeData) => void;

  constructor(ingest: GalleryIngest, onIngested: (result: IngestResult) => void) {
    this.ingest = ingest;
    this.onIngested = onIngested;
    this.listener = (data: photoAccessHelper.ChangeData) => {
      this.onChange(data);
    };
  }

  /** Catches up on images added while the app was not running (see catchUpGallery). */
  async catchUp(context: common.Context): Promise<void> {
    const result: IngestResult | undefined = await catchUpGallery(context, this.ingest);
    if (result !== undefined) {
      this.onIngested(result);
    }
  }

  /** Asks for the gallery permission when needed and starts listening. Never throws. */
  async start(context: common.UIAbilityContext): Promise<WatchStatus> {
    if (this.helper !== undefined) {
      return 'watching';
    }
    try {
      const atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
      const answer: PermissionRequestResult = await atManager.requestPermissionsFromUser(context, [READ_IMAGEVIDEO]);
      if (answer.authResults.length === 0 || answer.authResults[0] !== 0) {
        return 'denied';
      }
      const helper: photoAccessHelper.PhotoAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
      helper.registerChange(photoAccessHelper.DefaultChangeUri.DEFAULT_PHOTO_URI, true, this.listener);
      this.helper = helper;
      hilog.info(0x0001, TAG, 'watching the gallery');
      return 'watching';
    } catch (e) {
      hilog.error(0x0001, TAG, 'could not watch the gallery: %{public}s', JSON.stringify(e));
      return 'failed';
    }
  }

  /** Stops listening and releases the helper. Safe to call twice. */
  stop(): void {
    const helper: photoAccessHelper.PhotoAccessHelper | undefined = this.helper;
    this.helper = undefined;
    if (helper === undefined) {
      return;
    }
    try {
      helper.unRegisterChange(photoAccessHelper.DefaultChangeUri.DEFAULT_PHOTO_URI, this.listener);
      helper.release();
    } catch (e) {
      hilog.warn(0x0001, TAG, 'could not stop watching: %{public}s', JSON.stringify(e));
    }
  }

  private onChange(data: photoAccessHelper.ChangeData): void {
    if (data.type !== photoAccessHelper.NotifyType.NOTIFY_ADD || data.uris.length === 0) {
      return;
    }
    hilog.info(0x0001, TAG, 'new gallery images: %{public}d', data.uris.length);
    this.ingest.ingest(data.uris).then((result: IngestResult) => {
      hilog.info(0x0001, TAG, 'added %{public}d, skipped %{public}d, empty %{public}d, unsaved %{public}d',
        result.added, result.skipped, result.empty, result.unsaved);
      this.onIngested(result);
    });
  }
}

const SCAN_STORE: string = 'gallery';
const KEY_LAST_ADDED: string = 'lastAdded';

/** Forgets which images were seen, so the next catch-up reads the whole gallery (Demo setup). */
export function forgetSeenImages(context: common.Context): void {
  const store: preferences.Preferences = preferences.getPreferencesSync(context, { name: SCAN_STORE });
  store.putSync(KEY_LAST_ADDED, 0);
  store.flush();
}

/**
 * Catches up on images added while the app was not running: asks the gallery for the assets added
 * after the newest one seen before, and hands them to `ingest`. The first call only remembers
 * the newest asset, so an old gallery is not imported. Images the watcher already took are skipped
 * by `GalleryIngest` (same uri). Needs READ_IMAGEVIDEO; never throws, returns undefined when there
 * was nothing to do or the gallery could not be read.
 */
export async function catchUpGallery(context: common.Context, ingest: GalleryIngest): Promise<IngestResult | undefined> {
  let helper: photoAccessHelper.PhotoAccessHelper | undefined = undefined;
  try {
    const store: preferences.Preferences = preferences.getPreferencesSync(context, { name: SCAN_STORE });
    const last: number = store.getSync(KEY_LAST_ADDED, -1) as number;
    helper = photoAccessHelper.getPhotoAccessHelper(context);
    const predicates: dataSharePredicates.DataSharePredicates = new dataSharePredicates.DataSharePredicates();
    // From the last seen time on, that time included: another image may share it. Images already
    // saved are skipped by uri.
    if (last >= 0) {
      predicates.greaterThanOrEqualTo(photoAccessHelper.PhotoKeys.DATE_ADDED, last);
    }
    predicates.orderByDesc(photoAccessHelper.PhotoKeys.DATE_ADDED);
    const fetched: photoAccessHelper.FetchResult<photoAccessHelper.PhotoAsset> = await helper.getAssets({
      fetchColumns: [photoAccessHelper.PhotoKeys.DATE_ADDED],
      predicates: predicates
    });
    const assets: photoAccessHelper.PhotoAsset[] = await fetched.getAllObjects();
    fetched.close();
    if (assets.length === 0) {
      if (last < 0) {
        store.putSync(KEY_LAST_ADDED, 0);
        store.flush();
      }
      return undefined;
    }
    const newest: number = assets[0].get(photoAccessHelper.PhotoKeys.DATE_ADDED) as number;
    if (last < 0) {
      store.putSync(KEY_LAST_ADDED, newest);
      store.flush();
      hilog.info(0x0001, TAG, 'gallery baseline set; %{public}d older images left alone', assets.length);
      return undefined;
    }
    const uris: string[] = assets.map((asset: photoAccessHelper.PhotoAsset) => asset.uri).reverse();
    hilog.info(0x0001, TAG, 'catching up on %{public}d images', uris.length);
    const result: IngestResult = await ingest.ingest(uris);
    // The cursor moves on only when every image was saved; otherwise the next scan tries again.
    if (result.unsaved === 0) {
      store.putSync(KEY_LAST_ADDED, newest);
      store.flush();
    }
    return result;
  } catch (e) {
    hilog.error(0x0001, TAG, 'could not catch up on the gallery: %{public}s', JSON.stringify(e));
    return undefined;
  } finally {
    if (helper !== undefined) {
      helper.release();
    }
  }
}

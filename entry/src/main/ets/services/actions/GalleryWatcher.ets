import { abilityAccessCtrl, common, PermissionRequestResult, Permissions } from '@kit.AbilityKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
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

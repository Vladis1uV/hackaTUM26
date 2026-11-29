import { common, Permissions } from '@kit.AbilityKit';
import { grantSelf } from './CallLogSystem';
import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'GalleryImport';
/** The Downloads folder as an app sees it (on the emulator, hdc puts files into Docs/Download). */
const DOWNLOADS: string = '/storage/Users/currentUser/Download';
const PERMISSIONS: Permissions[] = ['ohos.permission.READ_WRITE_DOWNLOAD_DIRECTORY', 'ohos.permission.WRITE_IMAGEVIDEO'];
const IMAGE: RegExp = new RegExp('\\.(jpe?g|png)$', 'i');

/**
 * Demo setup, system build: copies the image files in Downloads into the gallery as ordinary
 * photos, so the demo phone has a real-looking gallery. The gallery watcher then picks them up
 * like any new photo. Returns how many were copied; throws an Error fit to show.
 */
export async function copyDownloadsToGallery(context: common.UIAbilityContext): Promise<number> {
  // Restricted permissions the user dialog refuses; the system build grants them to itself.
  try {
    await grantSelf(context, PERMISSIONS);
  } catch (e) {
    hilog.error(0x0001, TAG, 'grant failed: %{public}s', JSON.stringify(e));
    throw new Error('The app may not read Downloads or write the gallery.');
  }
  const names: string[] = fileIo.listFileSync(DOWNLOADS).filter((name: string) => IMAGE.test(name)).sort();
  if (names.length === 0) {
    throw new Error('There are no .jpg or .png files in Downloads.');
  }
  const helper: photoAccessHelper.PhotoAccessHelper = photoAccessHelper.getPhotoAccessHelper(context);
  let copied: number = 0;
  try {
    for (const name of names) {
      const dot: number = name.lastIndexOf('.');
      const extension: string = name.substring(dot + 1).toLowerCase() === 'png' ? 'png' : 'jpg';
      const uri: string = await helper.createAsset(photoAccessHelper.PhotoType.IMAGE, extension,
        { title: name.substring(0, dot) });
      const source: fileIo.File = fileIo.openSync(`${DOWNLOADS}/${name}`, fileIo.OpenMode.READ_ONLY);
      const target: fileIo.File = fileIo.openSync(uri, fileIo.OpenMode.READ_WRITE);
      try {
        fileIo.copyFileSync(source.fd, target.fd);
        copied++;
      } finally {
        fileIo.closeSync(source);
        fileIo.closeSync(target);
      }
    }
  } catch (e) {
    hilog.error(0x0001, TAG, 'copying into the gallery failed: %{public}s', JSON.stringify(e));
    if (copied === 0) {
      throw new Error(`Could not copy into the gallery (${JSON.stringify(e)}).`);
    }
  } finally {
    helper.release();
  }
  return copied;
}

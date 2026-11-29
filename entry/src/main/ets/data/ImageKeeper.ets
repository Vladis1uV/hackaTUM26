import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'ImageKeeper';
/** The folder, under the keeper's base folder, where kept images live. */
const FOLDER: string = 'images';
const EXTENSION: RegExp = new RegExp('\\.([A-Za-z0-9]{1,5})$');

/**
 * The file name a kept image gets: the capture's id, with the extension of the picked uri
 * when it has one. A uri may carry a query or a fragment after the name; they are not part
 * of the extension.
 */
export function keptImageName(uri: string, captureId: string): string {
  const path: string = uri.split('?')[0].split('#')[0];
  const lastPart: string = path.substring(path.lastIndexOf('/') + 1);
  const match: RegExpMatchArray | null = lastPart.match(EXTENSION);
  return match === null ? captureId : `${captureId}.${match[1].toLowerCase()}`;
}

/** Where the kept image of a capture is, as a path in the app sandbox, under `baseDir`. */
export function keptImagePath(baseDir: string, uri: string, captureId: string): string {
  return `${baseDir}/${FOLDER}/${keptImageName(uri, captureId)}`;
}

/**
 * Keeps a copy of an image the user picked, inside the app sandbox. The picker's uri can be
 * read only for a while; the copy can be shown again after the app was closed.
 *
 * The base folder must be one the system backup does not take. The backup profile
 * (`resources/base/profile/backup_config.json`) includes the files folders, so the app passes
 * its database folder (`context.databaseDir`): it is kept by the system like the files folder,
 * and it is not in the backup. An image the app promises to keep on the phone must not leave it
 * in a backup or a device transfer either.
 */
export class ImageKeeper {
  private readonly baseDir: string;

  constructor(baseDir: string) {
    this.baseDir = baseDir;
  }

  /**
   * Copies the image behind `uri` and returns the copy as a `file://` uri an Image can show,
   * or '' when it could not be copied. Never throws: a capture is still worth saving without
   * its picture.
   */
  keep(uri: string, captureId: string): string {
    const target: string = keptImagePath(this.baseDir, uri, captureId);
    let source: fileIo.File | undefined = undefined;
    try {
      const folder: string = `${this.baseDir}/${FOLDER}`;
      if (!fileIo.accessSync(folder)) {
        fileIo.mkdirSync(folder, true);
      }
      source = fileIo.openSync(uri, fileIo.OpenMode.READ_ONLY);
      fileIo.copyFileSync(source.fd, target);
      return `file://${target}`;
    } catch (e) {
      hilog.error(0x0001, TAG, 'keeping the image failed: %{public}s', JSON.stringify(e));
      this.removeQuietly(target);
      return '';
    } finally {
      if (source !== undefined) {
        try {
          fileIo.closeSync(source);
        } catch (e) {
          hilog.warn(0x0001, TAG, 'could not close the picked image: %{public}s', JSON.stringify(e));
        }
      }
    }
  }

  /** Removes a copy made by `keep`, given what `keep` returned. Used when the capture was not saved after all. */
  drop(keptUri: string): void {
    const prefix: string = `file://${this.baseDir}/${FOLDER}/`;
    if (keptUri.startsWith(prefix)) {
      this.removeQuietly(keptUri.substring('file://'.length));
    }
  }

  private removeQuietly(path: string): void {
    try {
      if (fileIo.accessSync(path)) {
        fileIo.unlinkSync(path);
      }
    } catch (e) {
      hilog.warn(0x0001, TAG, 'could not remove %{public}s: %{public}s', path, JSON.stringify(e));
    }
  }
}

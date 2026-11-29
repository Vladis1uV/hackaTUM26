import { fileIo } from '@kit.CoreFileKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { InboxFiles } from './InboxRecovery';

const TAG: string = 'SandboxFile';

/** The file operations of the stores, on the app sandbox. */
export class SandboxFiles implements InboxFiles {
  exists(path: string): boolean {
    return fileIo.accessSync(path);
  }

  readText(path: string): string {
    return fileIo.readTextSync(path);
  }

  rename(from: string, to: string): void {
    fileIo.renameSync(from, to);
  }
}

/**
 * writeSync may write fewer bytes than asked without throwing. Keep writing until the whole
 * text is on disk, and fail rather than let a truncated file replace the saved one.
 */
function writeFully(fd: number, text: string): void {
  const encoded: Uint8Array = util.TextEncoder.create('utf-8').encodeInto(text);
  const bytes: ArrayBuffer = encoded.buffer.slice(encoded.byteOffset, encoded.byteOffset + encoded.byteLength);
  let offset: number = 0;
  while (offset < bytes.byteLength) {
    const written: number = fileIo.writeSync(fd, bytes.slice(offset));
    if (written <= 0) {
      throw new Error(`Write stopped after ${offset} of ${bytes.byteLength} bytes.`);
    }
    offset += written;
  }
}

function removeQuietly(path: string): void {
  try {
    fileIo.unlinkSync(path);
  } catch (e) {
    hilog.warn(0x0001, TAG, 'could not remove temp file: %{public}s', JSON.stringify(e));
  }
}

/**
 * Writes `text` to a temporary file, checks that every byte was written, flushes it, then
 * renames it over `path`. A failed, short or interrupted save therefore leaves the previous
 * file intact.
 */
export function writeAtomically(path: string, text: string): void {
  const tempPath: string = `${path}.tmp`;
  const file: fileIo.File = fileIo.openSync(tempPath,
    fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
  try {
    writeFully(file.fd, text);
    fileIo.fsyncSync(file.fd);
  } catch (e) {
    fileIo.closeSync(file);
    removeQuietly(tempPath);
    throw e as Error;
  }
  fileIo.closeSync(file);
  fileIo.renameSync(tempPath, path);
}

/** The log gets the file name only, not the sandbox path. */
export function fileNameOf(path: string): string {
  return path.substring(path.lastIndexOf('/') + 1);
}

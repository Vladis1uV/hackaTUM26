import { textRecognition } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'OcrService';

/** On-device text recognition (Core Vision Kit). Not available on the emulator. */
export class OcrService {
  private ready: boolean = false;

  isSupported(): boolean {
    return canIUse('SystemCapability.AI.OCR.TextRecognition');
  }

  async recognizeFromUri(uri: string): Promise<string> {
    if (!this.ready) {
      this.ready = await textRecognition.init();
      if (!this.ready) {
        throw new Error('Text recognition could not be initialised on this device.');
      }
    }
    const file: fileIo.File = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
    let source: image.ImageSource | undefined = undefined;
    let pixelMap: image.PixelMap | undefined = undefined;
    try {
      source = image.createImageSource(file.fd);
      const decoded: image.PixelMap = await source.createPixelMap();
      pixelMap = decoded;
      const info: textRecognition.VisionInfo = { pixelMap: decoded };
      const config: textRecognition.TextRecognitionConfiguration = { isDirectionDetectionSupported: true };
      const result: textRecognition.TextRecognitionResult = await textRecognition.recognizeText(info, config);
      return result.value.trim();
    } finally {
      // Every native resource gets its own release attempt: a failure while decoding or
      // while releasing one of them must not leave the others held.
      const heldPixelMap: image.PixelMap | undefined = pixelMap;
      const heldSource: image.ImageSource | undefined = source;
      await this.releaseQuietly('pixel map', async (): Promise<void> => {
        if (heldPixelMap !== undefined) {
          await heldPixelMap.release();
        }
      });
      await this.releaseQuietly('image source', async (): Promise<void> => {
        if (heldSource !== undefined) {
          await heldSource.release();
        }
      });
      await this.releaseQuietly('file', async (): Promise<void> => {
        await fileIo.close(file);
      });
    }
  }

  private async releaseQuietly(what: string, release: () => Promise<void>): Promise<void> {
    try {
      await release();
    } catch (e) {
      hilog.warn(0x0001, TAG, 'could not release %{public}s: %{public}s', what, JSON.stringify(e));
    }
  }
}

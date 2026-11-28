import { textRecognition } from '@kit.CoreVisionKit';
import { image } from '@kit.ImageKit';
import { fileIo } from '@kit.CoreFileKit';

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
    let pixelMap: image.PixelMap | undefined = undefined;
    try {
      const source: image.ImageSource = image.createImageSource(file.fd);
      pixelMap = await source.createPixelMap();
      await source.release();
    } finally {
      await fileIo.close(file);
    }
    try {
      const info: textRecognition.VisionInfo = { pixelMap: pixelMap };
      const config: textRecognition.TextRecognitionConfiguration = { isDirectionDetectionSupported: true };
      const result: textRecognition.TextRecognitionResult = await textRecognition.recognizeText(info, config);
      return result.value.trim();
    } finally {
      await pixelMap.release();
    }
  }
}

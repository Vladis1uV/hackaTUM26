import { BusinessError } from '@kit.BasicServicesKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Recognizer } from '../../model/Recognizer';
import { OcrService } from '../OcrService';
import { pickRecognizer } from './PickRecognizer';
import { SimulatedRecognizer } from './SimulatedRecognizer';

const TAG: string = 'VisionKitRecognizer';

/** Real on-device text recognition (Core Vision Kit), through OcrService. */
export class VisionKitRecognizer implements Recognizer {
  readonly simulated: boolean = false;
  private readonly ocr: OcrService;

  constructor(ocr: OcrService = new OcrService()) {
    this.ocr = ocr;
  }

  async recognize(uri: string): Promise<string> {
    try {
      return await this.ocr.recognizeFromUri(uri);
    } catch (e) {
      // OcrService's own errors are written for the user. Kit calls reject with a
      // BusinessError (it has a numeric code), whose message is not.
      const code: number | undefined = (e as BusinessError).code;
      if (e instanceof Error && typeof code !== 'number') {
        throw e;
      }
      hilog.warn(0x0001, TAG, 'recognition failed: %{public}s', JSON.stringify(e));
      throw new Error('The text in this image could not be read.');
    }
  }
}

/** Vision Kit where `canIUse('SystemCapability.AI.OCR.TextRecognition')` is true, else the simulation. */
export function chooseRecognizer(): Recognizer {
  const ocr: OcrService = new OcrService();
  return pickRecognizer(ocr.isSupported(), () => new VisionKitRecognizer(ocr), () => new SimulatedRecognizer());
}

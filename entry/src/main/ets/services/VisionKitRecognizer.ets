import { RecognitionSource, Recognizer } from '../model/Recognizer';
import { OcrService } from './OcrService';
import { OpenAiVisionRecognizer } from './understanding/OpenAiVisionRecognizer';
import { pickRecognizer } from './understanding/RecognizerChoice';

/** Real text recognition on the device, through Core Vision Kit (`OcrService`). */
export class VisionKitRecognizer implements Recognizer {
  readonly source: RecognitionSource = 'device';
  private readonly ocr: OcrService = new OcrService();

  recognize(uri: string): Promise<string> {
    return this.ocr.recognizeFromUri(uri);
  }
}

/**
 * The recognizer for this device and key: Core Vision Kit where it exists (the phone); the
 * OpenAI model where it does not (the emulator) and `apiKey` is set; the offline simulation
 * otherwise.
 */
export function chooseRecognizer(apiKey: string): Recognizer {
  return pickRecognizer((capability: string) => canIUse(capability), () => apiKey.trim().length > 0,
    () => new VisionKitRecognizer(), () => new OpenAiVisionRecognizer(apiKey));
}

import { Recognizer } from '../../model/Recognizer';
import { SimulatedRecognizer } from './SimulatedRecognizer';

/** The system capability of on-device text recognition (Core Vision Kit). */
export const OCR_CAPABILITY: string = 'SystemCapability.AI.OCR.TextRecognition';

/**
 * Core Vision Kit when the device has text recognition (the phone); otherwise the OpenAI model
 * when a key is saved (the emulator); otherwise the offline simulation. The two real ones are
 * made by the caller, so this choice has no Kit import and can be tested anywhere;
 * `chooseRecognizer()` in services/VisionKitRecognizer.ets supplies them.
 */
export function pickRecognizer(canUse: (capability: string) => boolean, hasKey: () => boolean,
  makeDevice: () => Recognizer, makeCloud: () => Recognizer): Recognizer {
  if (canUse(OCR_CAPABILITY)) {
    return makeDevice();
  }
  return hasKey() ? makeCloud() : new SimulatedRecognizer();
}

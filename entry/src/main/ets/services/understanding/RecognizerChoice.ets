import { Recognizer } from '../../model/Recognizer';
import { SimulatedRecognizer } from './SimulatedRecognizer';

/** The system capability of on-device text recognition (Core Vision Kit). */
export const OCR_CAPABILITY: string = 'SystemCapability.AI.OCR.TextRecognition';

/**
 * The real recognizer when the device has text recognition. Otherwise `makeStandIn` (on the
 * emulator, the cloud model reading the image), or the offline simulation when there is none. The
 * real one is made by `makeReal`, so this choice has no Kit import and can be tested anywhere;
 * `chooseRecognizer()` in services/VisionKitRecognizer.ets supplies both arguments.
 */
export function pickRecognizer(canUse: (capability: string) => boolean, makeReal: () => Recognizer,
  makeStandIn?: () => Recognizer): Recognizer {
  if (canUse(OCR_CAPABILITY)) {
    return makeReal();
  }
  return makeStandIn !== undefined ? makeStandIn() : new SimulatedRecognizer();
}

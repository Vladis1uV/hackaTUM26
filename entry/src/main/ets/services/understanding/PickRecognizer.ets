import { Recognizer } from '../../model/Recognizer';

/**
 * The real recognizer where the device has text recognition, the simulated one elsewhere.
 * Kept free of Kit imports so both branches can be unit-tested; chooseRecognizer() passes the
 * real capability check.
 */
export function pickRecognizer(ocrAvailable: boolean, makeReal: () => Recognizer,
  makeSimulated: () => Recognizer): Recognizer {
  return ocrAvailable ? makeReal() : makeSimulated();
}

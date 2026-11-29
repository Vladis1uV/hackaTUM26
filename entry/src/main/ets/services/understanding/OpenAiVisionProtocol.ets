import { OPENAI_MODEL, readOpenAiOutputText } from './OpenAiProtocol';

/**
 * Request and answer for reading the text in one image with the OpenAI model. Used only on
 * the emulator, which has no on-device text recognition: there the cloud model stands in for
 * Core Vision Kit. Kept free of Kit imports so it can be unit-tested.
 */

/** Images are scaled so the longer side is at most this, which keeps the request small. */
export const VISION_MAX_SIDE: number = 1280;

/** What the model answers for an image without text. */
export const NO_TEXT_MARK: string = '(no text)';

export const VISION_PROMPT: string = 'You stand in for the on-device text recognition of a phone. ' +
  'Transcribe all text visible in this image, line by line, exactly as written, in its original language. ' +
  'Do not describe the image, do not translate, do not add anything. ' +
  `If the image contains no text, answer exactly ${NO_TEXT_MARK}`;

const VISION_MAX_OUTPUT_TOKENS: number = 4000;

/** The request body for one JPEG image, given as base64. */
export function buildVisionBody(base64Jpeg: string): string {
  return '{"model":"' + OPENAI_MODEL + '",' +
    '"input":[{"role":"user","content":[' +
    '{"type":"input_text","text":' + JSON.stringify(VISION_PROMPT) + '},' +
    '{"type":"input_image","image_url":' + JSON.stringify('data:image/jpeg;base64,' + base64Jpeg) +
    ',"detail":"high"}]}],' +
    '"reasoning":{"effort":"low"},' +
    '"max_output_tokens":' + VISION_MAX_OUTPUT_TOKENS + ',' +
    '"store":false}';
}

/**
 * The text read from a 200 response: trimmed, and '' when the model says there is none.
 * Throws an ExtractionError for a refusal, a cut-off answer or a response without text.
 */
export function readVisionText(raw: string): string {
  const text: string = readOpenAiOutputText(raw).trim();
  return text === NO_TEXT_MARK ? '' : text;
}

/** The size an image of `width` × `height` is scaled to; never larger than it is. */
export function visionSize(width: number, height: number): number[] {
  const longer: number = Math.max(width, height);
  if (longer <= VISION_MAX_SIDE || longer <= 0) {
    return [width, height];
  }
  const factor: number = VISION_MAX_SIDE / longer;
  return [Math.max(1, Math.round(width * factor)), Math.max(1, Math.round(height * factor))];
}

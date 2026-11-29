import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { Recognizer } from '../model/Recognizer';
import {
  describeNetworkFailure,
  describeOpenAiFailure,
  hasAuthorizationErrorHeader,
  OPENAI_ENDPOINT,
  openAiHeaders
} from './understanding/OpenAiProtocol';
import { buildVisionBody, readVisionText, visionSize } from './understanding/OpenAiVisionProtocol';

const TAG: string = 'OpenAiVisionRecognizer';

/**
 * Emulator only: the emulator has no on-device text recognition, so the image is sent to the
 * OpenAI model, which reads its text. This stands in for Core Vision Kit and is labelled as a
 * simulation on screen; the disclosure says the image is sent. Without a key it falls back to
 * `fallback` (the offline simulation), so nothing is sent.
 */
export class OpenAiVisionRecognizer implements Recognizer {
  readonly simulated: boolean = true;
  private readonly apiKey: () => string;
  private readonly fallback: Recognizer;

  constructor(apiKey: () => string, fallback: Recognizer) {
    this.apiKey = apiKey;
    this.fallback = fallback;
  }

  async recognize(uri: string): Promise<string> {
    const key: string = this.apiKey().trim();
    if (key.length === 0) {
      return this.fallback.recognize(uri);
    }
    const jpeg: string = await this.scaledJpegBase64(uri);
    const client: http.HttpRequest = http.createHttp();
    let response: http.HttpResponse;
    try {
      response = await client.request(OPENAI_ENDPOINT, {
        method: http.RequestMethod.POST,
        header: openAiHeaders(key),
        extraData: buildVisionBody(jpeg),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 60000
      });
    } catch (e) {
      throw describeNetworkFailure((e as BusinessError).code);
    } finally {
      client.destroy();
    }
    const raw: string = response.result as string;
    if (response.responseCode !== 200) {
      throw describeOpenAiFailure(response.responseCode, raw, hasAuthorizationErrorHeader(response.header));
    }
    return readVisionText(raw);
  }

  /** The image at `uri` as a JPEG, scaled down to a sensible size, in base64. */
  private async scaledJpegBase64(uri: string): Promise<string> {
    const file: fileIo.File = await fileIo.open(uri, fileIo.OpenMode.READ_ONLY);
    let source: image.ImageSource | undefined = undefined;
    let pixelMap: image.PixelMap | undefined = undefined;
    let packer: image.ImagePacker | undefined = undefined;
    try {
      source = image.createImageSource(file.fd);
      const info: image.ImageInfo = await source.getImageInfo();
      const size: number[] = visionSize(info.size.width, info.size.height);
      pixelMap = await source.createPixelMap({ desiredSize: { width: size[0], height: size[1] } });
      packer = image.createImagePacker();
      const data: ArrayBuffer = await packer.packToData(pixelMap, { format: 'image/jpeg', quality: 80 });
      return new util.Base64Helper().encodeToStringSync(new Uint8Array(data));
    } finally {
      await this.releaseQuietly(packer, pixelMap, source);
      try {
        await fileIo.close(file);
      } catch (e) {
        hilog.warn(0x0001, TAG, 'could not close the image: %{public}s', JSON.stringify(e));
      }
    }
  }

  private async releaseQuietly(packer: image.ImagePacker | undefined, pixelMap: image.PixelMap | undefined,
    source: image.ImageSource | undefined): Promise<void> {
    try {
      if (packer !== undefined) {
        await packer.release();
      }
      if (pixelMap !== undefined) {
        await pixelMap.release();
      }
      if (source !== undefined) {
        await source.release();
      }
    } catch (e) {
      hilog.warn(0x0001, TAG, 'could not release an image resource: %{public}s', JSON.stringify(e));
    }
  }
}

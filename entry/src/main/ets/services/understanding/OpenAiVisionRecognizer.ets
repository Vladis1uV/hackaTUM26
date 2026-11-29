import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { image } from '@kit.ImageKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { RecognitionSource, Recognizer } from '../../model/Recognizer';
import { withOneRetry } from './OneRetry';
import {
  describeNetworkFailure,
  describeOpenAiFailure,
  hasAuthorizationErrorHeader,
  missingKeyError,
  OPENAI_ENDPOINT,
  openAiHeaders
} from './OpenAiProtocol';
import { buildVisionBody, readVisionText, visionSize } from './VisionPrompt';
import { pickRecognizer } from './RecognizerChoice';

const TAG: string = 'OpenAiVisionRecognizer';

/**
 * Emulator only: the emulator has no on-device text recognition, so the image is sent to the
 * OpenAI model, which copies out the text written in it (the prompt in VisionPrompt.ets). The
 * screens label such a capture "Text read by the cloud model (OpenAI)".
 */
export class OpenAiVisionRecognizer implements Recognizer {
  readonly source: RecognitionSource = 'cloud';
  private readonly apiKey: string;

  constructor(apiKey: string) {
    this.apiKey = apiKey.trim();
  }

  async recognize(uri: string): Promise<string> {
    if (this.apiKey.length === 0) {
      throw missingKeyError();
    }
    const body: string = buildVisionBody(await this.scaledJpegBase64(uri));
    return withOneRetry<string>(() => this.requestOnce(body));
  }

  private async requestOnce(body: string): Promise<string> {
    const client: http.HttpRequest = http.createHttp();
    let response: http.HttpResponse;
    try {
      response = await client.request(OPENAI_ENDPOINT, {
        method: http.RequestMethod.POST,
        header: openAiHeaders(this.apiKey),
        extraData: body,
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

  /** The image at `uri` as a JPEG (quality 80), scaled to at most 1600 px, in base64. */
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

/** The recognizer for the saved key: the OpenAI model with one, the offline simulation without. */
export function chooseRecognizer(apiKey: string): Recognizer {
  return pickRecognizer(() => apiKey.trim().length > 0, () => new OpenAiVisionRecognizer(apiKey));
}

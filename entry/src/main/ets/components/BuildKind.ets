import { bundleManager } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'BuildKind';

/**
 * True when this install is the system build (signed as a system app, on the emulator), whose
 * gallery photos become captures by themselves. False for the ordinary build on the phone,
 * which keeps the manual picker, and false when the bundle cannot be read.
 */
export function isSystemBuild(): boolean {
  try {
    const info: bundleManager.BundleInfo = bundleManager.getBundleInfoForSelfSync(
      bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
    return info.appInfo.systemApp;
  } catch (e) {
    hilog.error(0x0001, TAG, 'bundle info unavailable: %{public}s', JSON.stringify(e));
    return false;
  }
}

let imagesSentCache: boolean | undefined = undefined;

/**
 * True when new gallery images are sent to the OpenAI model to read their text: the system
 * build (which watches the gallery) on a device without on-device text recognition, that is
 * the emulator. The disclosures on screen say so only then.
 */
export function imagesGoToCloud(): boolean {
  if (imagesSentCache === undefined) {
    imagesSentCache = isSystemBuild() && !canIUse('SystemCapability.AI.OCR.TextRecognition');
  }
  return imagesSentCache;
}

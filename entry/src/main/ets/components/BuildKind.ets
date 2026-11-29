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

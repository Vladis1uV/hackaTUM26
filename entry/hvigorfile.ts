// @ts-nocheck – Template file, only used when copied into a project directory
import { hapTasks, OhosHapContext, OhosPluginId } from '@ohos/hvigor-ohos-plugin';
import { HvigorNode, HvigorPlugin } from '@ohos/hvigor';

/**
 * The system build (emulator) reads the gallery, so it requests READ_IMAGEVIDEO. The ordinary
 * build (phone) must not: a retail phone refuses to install an ordinary app that requests it
 * (9568289). So the permission is added here, only when SLEEPINGPHONE_SYSTEM_BUILD=1, which
 * scripts/system-run.mjs sets. module.json5 itself stays the ordinary build.
 */
const SYSTEM_BUILD_PERMISSIONS = [
  {
    name: 'ohos.permission.READ_IMAGEVIDEO',
    reason: '$string:gallery_reason',
    usedScene: { abilities: ['EntryAbility'], when: 'inuse' }
  },
  // The call log (T-601): read the last 30 days, and write the demo month of calls. The app
  // grants these two to itself, which needs GRANT_SENSITIVE_PERMISSIONS at system_core.
  {
    name: 'ohos.permission.READ_CALL_LOG',
    reason: '$string:call_log_reason',
    usedScene: { abilities: ['EntryAbility'], when: 'inuse' }
  },
  {
    name: 'ohos.permission.WRITE_CALL_LOG',
    reason: '$string:call_log_reason',
    usedScene: { abilities: ['EntryAbility'], when: 'inuse' }
  },
  { name: 'ohos.permission.GRANT_SENSITIVE_PERMISSIONS' },
  // Demo setup copies the sample images in Downloads into the gallery.
  {
    name: 'ohos.permission.WRITE_IMAGEVIDEO',
    reason: '$string:gallery_write_reason',
    usedScene: { abilities: ['EntryAbility'], when: 'inuse' }
  },
  {
    name: 'ohos.permission.READ_WRITE_DOWNLOAD_DIRECTORY',
    reason: '$string:gallery_write_reason',
    usedScene: { abilities: ['EntryAbility'], when: 'inuse' }
  }
];

function systemBuildPermissions(): HvigorPlugin {
  return {
    pluginId: 'systemBuildPermissions',
    apply(node: HvigorNode) {
      if (process.env.SLEEPINGPHONE_SYSTEM_BUILD !== '1') {
        return;
      }
      const context = node.getContext(OhosPluginId.OHOS_HAP_PLUGIN) as OhosHapContext;
      const moduleJson = context.getModuleJsonOpt();
      const requested = moduleJson.module.requestPermissions ?? [];
      const names = requested.map((permission) => permission.name);
      moduleJson.module.requestPermissions = requested.concat(
        SYSTEM_BUILD_PERMISSIONS.filter((permission) => !names.includes(permission.name)));
      context.setModuleJsonOpt(moduleJson);
    }
  };
}

export default {
  system: hapTasks /* Built-in plugin of Hvigor. It cannot be modified. */,
  plugins: [systemBuildPermissions()] /* Custom plugin to extend the functionality of Hvigor. */,
};

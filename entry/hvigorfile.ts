// @ts-nocheck – Template file, only used when copied into a project directory
import { hapTasks, OhosHapContext, OhosPluginId } from '@ohos/hvigor-ohos-plugin';
import { hvigor, HvigorNode, HvigorPlugin } from '@ohos/hvigor';

// Permissions only a system app may hold. Declaring them in module.json5 would make the
// ordinary build fail to install (9568289), so they are added only to the system build,
// which scripts/system-run.mjs starts with `-p systemApp=true`. See docs/build-system-app.md.
const SYSTEM_APP_PERMISSIONS = [
  {
    name: 'ohos.permission.READ_IMAGEVIDEO',
    reason: '$string:gallery_reason',
    usedScene: { abilities: ['EntryAbility'], when: 'inuse' }
  }
];

function systemAppPermissions(): HvigorPlugin {
  return {
    pluginId: 'systemAppPermissions',
    apply(node: HvigorNode) {
      if (hvigor.getParameter().getExtParam('systemApp') !== 'true') {
        return;
      }
      const context = node.getContext(OhosPluginId.OHOS_HAP_PLUGIN) as OhosHapContext;
      const moduleJson = context.getModuleJsonOpt();
      const declared = moduleJson.module.requestPermissions ?? [];
      const missing = SYSTEM_APP_PERMISSIONS.filter((p) => !declared.some((d) => d.name === p.name));
      moduleJson.module.requestPermissions = [...declared, ...missing];
      context.setModuleJsonOpt(moduleJson);
    }
  };
}

export default {
  system: hapTasks /* Built-in plugin of Hvigor. It cannot be modified. */,
  plugins: [systemAppPermissions()] /* Custom plugin to extend the functionality of Hvigor. */,
};

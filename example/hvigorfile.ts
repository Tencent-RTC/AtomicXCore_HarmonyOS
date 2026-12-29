import { hvigor } from '@ohos/hvigor';
import { appTasks, OhosAppContext, OhosPluginId } from '@ohos/hvigor-ohos-plugin';
import * as fs from 'fs';
import * as path from 'path';

type AppProfile = ReturnType<OhosAppContext['getBuildProfileOpt']>;
interface LocalSigning {
  signingConfigs: NonNullable<AppProfile['app']['signingConfigs']>;
  products: Record<string, string>;
}

// DevEco may create a signing profile without assigning it to the default product.
// Keep this machine's signing material outside the shared project configuration.
hvigor.afterNodeEvaluate(node => {
  const context = node.getContext(OhosPluginId.OHOS_APP_PLUGIN) as OhosAppContext | undefined;
  if (!context || context.getBuildMode() !== 'debug') {
    return;
  }
  const profile = context.getBuildProfileOpt();
  const product = profile.app.products?.find(item => item.name === 'default');
  if (!product) {
    return;
  }
  const configs = profile.app.signingConfigs ?? [];
  const selected = product.signingConfig ?? product.name;
  if (configs.some(item => item.name === selected)) {
    // Prefer a freshly generated IDE profile over an older local copy.
    product.signingConfig = selected;
  } else {
    const file = path.join(context.getProjectPath(), 'signing.local.json');
    if (!fs.existsSync(file)) {
      return;
    }
    let local: LocalSigning;
    try {
      local = JSON.parse(fs.readFileSync(file, 'utf8')) as LocalSigning;
    } catch {
      throw new Error('Cannot read signing.local.json. Check the local debug signing configuration.');
    }
    const name = product.signingConfig ?? local?.products?.[product.name];
    const config = Array.isArray(local?.signingConfigs) && local.signingConfigs.find(item => item.name === name);
    if (!name || !config) {
      throw new Error('Missing debug signature for the default product in signing.local.json.');
    }
    profile.app.signingConfigs = [...configs, config];
    product.signingConfig = name;
  }
  context.setBuildProfileOpt(profile);
});

export default {
  system: appTasks,
  plugins: []
};

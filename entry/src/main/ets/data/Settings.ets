import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';

const STORE_NAME: string = 'settings';
const KEY_OPENAI_API_KEY: string = 'openaiApiKey';

/** The API key lives only on the device, never in the repository or the package. */
export class Settings {
  private readonly store: preferences.Preferences;

  constructor(context: common.Context) {
    this.store = preferences.getPreferencesSync(context, { name: STORE_NAME });
  }

  /** The OpenAI API key, or an empty string when none is saved. */
  getOpenAiApiKey(): string {
    return this.store.getSync(KEY_OPENAI_API_KEY, '') as string;
  }

  async setOpenAiApiKey(value: string): Promise<void> {
    this.store.putSync(KEY_OPENAI_API_KEY, value.trim());
    await this.store.flush();
  }
}

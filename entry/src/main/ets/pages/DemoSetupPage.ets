import { hilog } from '@kit.PerformanceAnalysisKit';
import { Settings } from '../data/Settings';
import { cleanApiKey, maskedKey } from '../components/DigestFormat';

const TAG: string = 'DemoSetupPage';

function errorMessage(e: Object): string {
  const message: string | undefined = (e as Error).message;
  return message !== undefined && message.length > 0 ? message : JSON.stringify(e);
}

/**
 * Demo setup: the one place where the key for the simulated system model is entered. It is
 * reached only by a long press on the digest title, so it is not part of the normal flow.
 * The key is stored with `Settings.setOpenAiApiKey` and never shown in full after saving.
 */
@Component
export struct DemoSetupPage {
  @State hasKey: boolean = false;
  @State keyHint: string = '';
  @State editing: boolean = false;
  @State keyInput: string = '';
  @State notice: ResourceStr = '';
  @State noticeIsError: boolean = false;

  private settings: Settings | undefined = undefined;

  aboutToAppear(): void {
    const context: Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      return;
    }
    try {
      this.settings = new Settings(context);
      this.refresh();
    } catch (e) {
      hilog.error(0x0001, TAG, 'settings unavailable: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    }
  }

  private refresh(): void {
    const key: string = this.settings !== undefined ? this.settings.getOpenAiApiKey() : '';
    this.hasKey = key.length > 0;
    this.keyHint = this.hasKey ? maskedKey(key) : '';
    this.editing = !this.hasKey;
  }

  private async save(): Promise<void> {
    if (this.settings === undefined || this.keyInput.trim().length === 0) {
      return;
    }
    // A pasted key can pick up spaces or letters changed by the keyboard; OpenAI then rejects
    // it with a bare "400 Bad Request". Clean what is safe to clean and refuse the rest.
    const value: string = cleanApiKey(this.keyInput);
    if (value.length === 0) {
      this.notice = $r('app.string.setup_key_invalid');
      this.noticeIsError = true;
      return;
    }
    try {
      await this.settings.setOpenAiApiKey(value);
      this.keyInput = '';
      this.refresh();
      this.notice = $r('app.string.setup_key_saved');
      this.noticeIsError = false;
    } catch (e) {
      hilog.error(0x0001, TAG, 'saving the key failed: %{public}s', JSON.stringify(e));
      this.notice = errorMessage(e as Object);
      this.noticeIsError = true;
    }
  }

  build() {
    NavDestination() {
      Column({ space: 12 }) {
        Text($r('app.string.setup_explanation'))
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
          .width('100%')

        Text($r('app.string.setup_key_label'))
          .fontSize(14)
          .fontColor($r('app.color.secondary_text'))
          .width('100%')

        if (this.editing) {
          TextInput({ text: this.keyInput, placeholder: $r('app.string.setup_key_placeholder') })
            .id('setupKeyInput')
            .type(InputType.Password)
            .onChange((value: string) => {
              this.keyInput = value;
            })
          Row({ space: 8 }) {
            Button($r('app.string.setup_key_save'))
              .id('setupKeySave')
              .enabled(this.keyInput.trim().length > 0)
              .onClick(() => {
                this.save();
              })
            if (this.hasKey) {
              Button($r('app.string.setup_key_cancel'))
                .backgroundColor($r('app.color.secondary_button'))
                .fontColor($r('app.color.primary_text'))
                .onClick(() => {
                  this.keyInput = '';
                  this.editing = false;
                })
            }
          }
        } else {
          Row({ space: 8 }) {
            Text(this.keyHint)
              .id('setupKeyHint')
              .fontSize(16)
              .fontColor($r('app.color.primary_text'))
              .layoutWeight(1)
            Button($r('app.string.setup_key_change'))
              .backgroundColor($r('app.color.secondary_button'))
              .fontColor($r('app.color.primary_text'))
              .onClick(() => {
                this.editing = true;
              })
          }
          .width('100%')
        }

        if (this.notice !== '') {
          Text(this.notice)
            .id('setupNotice')
            .fontSize(14)
            .fontColor(this.noticeIsError ? $r('app.color.error_text') : $r('app.color.secondary_text'))
            .width('100%')
        }
      }
      .width('100%')
      .padding(16)
    }
    .title($r('app.string.setup_title'))
    .backgroundColor($r('app.color.page_background'))
  }
}

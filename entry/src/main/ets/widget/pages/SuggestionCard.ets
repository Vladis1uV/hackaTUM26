/** One suggestion as the card gets it (the same shape as WidgetItem in WidgetData.ets). */
interface CardItem {
  id: string;
  title: string;
  why: string;
  calendar: boolean;
  lookUp: boolean;
  callBack: boolean;
}

const storage: LocalStorage = new LocalStorage();

/**
 * The home-screen card (T-604): up to three open suggestions about what is unusual for this
 * person, each with the buttons its fields give. It looks like a card of the system: a
 * neutral surface, small system-sized type, only a small name.
 */
@Entry(storage)
@Component
struct SuggestionCard {
  @LocalStorageProp('items') items: CardItem[] = [];
  @LocalStorageProp('empty') empty: boolean = true;
  @LocalStorageProp('demo') demo: boolean = false;

  /** Opens the app, which does what needs a window: the calendar, the browser, the Phone app. */
  private openApp(action: string, id: string): void {
    postCardAction(this, {
      action: 'router',
      abilityName: 'EntryAbility',
      params: { widgetAction: action, suggestionId: id }
    });
  }

  private dismiss(id: string): void {
    postCardAction(this, { action: 'message', params: { widgetAction: 'dismiss', suggestionId: id } });
  }

  /**
   * A small button. A real Button, not text with a tap handler: inside the List, a tap on text
   * went to the card as a whole (the launcher opened the app without the action).
   */
  @Builder
  chip(label: Resource, onTap: () => void) {
    Button(label, { type: ButtonType.Capsule, stateEffect: true })
      .fontSize(11)
      .fontWeight(FontWeight.Medium)
      .fontColor($r('app.color.accent'))
      .backgroundColor($r('app.color.accent_soft'))
      .height(26)
      .padding({ left: 10, right: 10 })
      .onClick(() => onTap())
  }

  @Builder
  row(item: CardItem) {
    Column({ space: 3 }) {
      Text(item.title)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(item.why)
        .fontSize(11)
        .fontColor($r('app.color.text_secondary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: 6 }) {
        if (item.calendar) {
          this.chip($r('app.string.widget_calendar'), () => this.openApp('calendar', item.id))
        }
        if (item.lookUp) {
          this.chip($r('app.string.widget_look_up'), () => this.openApp('lookUp', item.id))
        }
        if (item.callBack) {
          this.chip($r('app.string.widget_call_back'), () => this.openApp('callBack', item.id))
        }
        this.chip($r('app.string.widget_dismiss'), () => this.dismiss(item.id))
      }
      .margin({ top: 2 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: 10 }) {
      Row() {
        Text($r('app.string.widget_name'))
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.accent'))
        Blank()
        if (this.demo) {
          Text($r('app.string.widget_demo'))
            .fontSize(10)
            .fontColor($r('app.color.text_secondary'))
            .padding({ left: 6, right: 6, top: 1, bottom: 1 })
            .borderRadius(4)
            .borderWidth(1)
            .borderColor($r('app.color.border_subtle'))
        }
      }
      .width('100%')

      if (this.empty) {
        Text($r('app.string.widget_nothing'))
          .fontSize(13)
          .fontColor($r('app.color.text_secondary'))
          .width('100%')
          .layoutWeight(1)
          .textAlign(TextAlign.Start)
      } else {
        // A vertical list: the card shows every open suggestion and scrolls through them.
        List({ space: 12 }) {
          ForEach(this.items, (item: CardItem) => {
            ListItem() {
              this.row(item)
            }
          }, (item: CardItem) => item.id)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Auto)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .padding(14)
    .alignItems(HorizontalAlign.Start)
    // The app's look: its base colour with the same warm glow in the corner.
    .backgroundColor($r('app.color.bg_base'))
    .radialGradient({
      center: ['10%', '0%'],
      radius: '90%',
      colors: [[$r('app.color.glow_warm'), 0], [$r('app.color.glow_warm_end'), 1]]
    })
    .clip(true)
  }
}

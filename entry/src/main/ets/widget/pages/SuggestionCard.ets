interface CardItem {
  id: string;
  title: string;
  why: string;
  source: string;
  when: string;
  cal: boolean;
  look: boolean;
  call: boolean;
}

let storage: LocalStorage = new LocalStorage();

@Entry(storage)
@Component
struct SuggestionCard {
  @LocalStorageProp('items') items: CardItem[] = [];
  @LocalStorageProp('count') count: number = 0;
  @LocalStorageProp('demo') demo: boolean = false;

  open(op: string, id: string): void {
    postCardAction(this, {
      action: 'router',
      abilityName: 'EntryAbility',
      params: { op: op, id: id }
    });
  }

  dismiss(id: string): void {
    postCardAction(this, {
      action: 'message',
      params: { op: 'dismiss', id: id }
    });
  }

  @Builder
  chip(label: string, primary: boolean, onTap: () => void) {
    Text(label)
      .fontSize(12)
      .fontWeight(FontWeight.Medium)
      .fontColor(primary ? Color.White : $r('sys.color.font_primary'))
      .backgroundColor(primary ? '#0A59F7' : $r('sys.color.comp_background_tertiary'))
      .borderRadius(14)
      .padding({ left: 10, right: 10, top: 5, bottom: 5 })
      .margin({ right: 6 })
      .onClick(onTap)
  }

  @Builder
  row(item: CardItem) {
    Column() {
      Row() {
        Text(item.source === 'call' ? '☎' : (item.source === 'screenshot' ? '▢' : '◉'))
          .fontSize(12)
          .fontColor('#0A59F7')
          .margin({ right: 6 })
        Text(item.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        if (item.when.length > 0) {
          Text(item.when)
            .fontSize(11)
            .fontColor($r('sys.color.font_secondary'))
            .margin({ left: 6 })
        }
      }
      .width('100%')

      Text(item.why)
        .fontSize(12)
        .fontColor($r('sys.color.font_secondary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
        .margin({ top: 2, bottom: 6 })

      Row() {
        if (item.call) {
          this.chip('Call back', true, () => this.open('call', item.id))
        }
        if (item.cal) {
          this.chip('Add to calendar', true, () => this.open('calendar', item.id))
        }
        if (item.look) {
          this.chip('Look it up', false, () => this.open('look', item.id))
        }
        this.chip('Dismiss', false, () => this.dismiss(item.id))
      }
      .width('100%')
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  build() {
    Column() {
      Row() {
        Text('✦')
          .fontSize(13)
          .fontColor('#0A59F7')
          .margin({ right: 6 })
        Text('Unusual for you')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('sys.color.font_secondary'))
          .layoutWeight(1)
        if (this.demo) {
          Text('demo')
            .fontSize(10)
            .fontColor($r('sys.color.font_secondary'))
            .border({ width: 1, color: $r('sys.color.font_secondary'), radius: 6 })
            .padding({ left: 5, right: 5, top: 1, bottom: 1 })
        }
      }
      .width('100%')
      .margin({ bottom: 4 })

      if (this.count === 0) {
        Column() {
          Text('Nothing unusual today')
            .fontSize(14)
            .fontColor($r('sys.color.font_secondary'))
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Column() {
          ForEach(this.items, (item: CardItem, index: number) => {
            if (index > 0) {
              Divider().strokeWidth(0.5).color($r('sys.color.comp_divider'))
            }
            this.row(item)
          }, (item: CardItem) => item.id)
        }
        .layoutWeight(1)
        .clip(true)
      }
    }
    .width('100%')
    .height('100%')
    .padding(14)
    .backgroundColor($r('sys.color.comp_background_list_card'))
    .onClick(() => {
      postCardAction(this, { action: 'router', abilityName: 'EntryAbility', params: { op: 'open', id: '' } });
    })
  }
}

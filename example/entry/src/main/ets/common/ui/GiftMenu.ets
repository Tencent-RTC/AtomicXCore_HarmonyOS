import { tr } from '../Localization'
import { Action } from './Action'

export class GiftOption {
  id: string
  name: string
  label: string
  category: string

  constructor(id: string, name: string, coins: number, category: string) {
    this.id = id
    this.name = name || id
    this.label = tr($r('app.string.gift_option'), this.name, coins)
    this.category = category
  }
}

@Component
export struct GiftMenu {
  @Prop options: GiftOption[] = []
  @Prop enabledForRoom: boolean = true
  @Prop loadFailed: boolean = false
  @Prop busy: boolean = false
  @State private selectedID: string = ''
  @Require send: (id: string) => void
  @Require retry: () => void

  private selectedGift(): GiftOption {
    return this.options.find((item: GiftOption) => item.id === this.selectedID) ?? this.options[0]
  }

  @Builder
  private giftCategories() {
    Menu() {
      ForEach(this.options, (item: GiftOption, index: number) => {
        if (item.category && (!index || item.category !== this.options[index - 1].category)) {
          MenuItem({ content: item.category }).enabled(false)
        }
        MenuItem({ content: item.label }).selected(this.selectedGift().id === item.id).selectIcon(true)
          .onClick(() => this.selectedID = item.id)
      }, (item: GiftOption) => JSON.stringify([item.category, item.id, item.label]))
    }
  }

  build() {
    Column({ space: 12 }) {
      if (this.busy && !this.options.length) {
        LoadingProgress().height(36).width(36)
      } else if (!this.enabledForRoom) {
        Text($r('app.string.gift_disabled')).fontSize(16)
      } else if (!this.options.length) {
        if (!this.loadFailed) {
          Text($r('app.string.gift_empty')).fontSize(16)
        }
        Action({ label: $r('app.string.common_retry'), action: this.retry }).id('gift.retry')
      } else {
        Button({ type: ButtonType.Normal }) {
          Row({ space: 10 }) {
            Text(this.selectedGift().label).fontSize(16).layoutWeight(1)
            SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(16)
          }.width('100%')
        }.constraintSize({ minHeight: 48 }).width('100%').padding(12).backgroundColor('#E8F1FF')
        .borderRadius(9).enabled(!this.busy).bindMenu(this.giftCategories).id('gift.picker')
        Action({ label: this.busy ? $r('app.string.room_feature_working') : $r('app.string.gift_send'),
          filled: true, large: true, available: !this.busy, action: () => this.send(this.selectedGift().id) })
          .width('100%').id('gift.send')
      }
    }.width('100%')
  }
}

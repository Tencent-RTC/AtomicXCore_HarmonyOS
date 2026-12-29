@Component
export struct PageHeader {
  @StorageProp('safeTop') private top: number = 0
  @Prop title: ResourceStr = ''
  back?: () => void
  @Prop trailingAvailable: boolean = true
  @Prop trailing?: Resource = undefined
  trailingID: string = 'navigation.more'
  more?: () => void

  build() {
    Row() {
      if (this.back) {
        Button({ type: ButtonType.Normal }) {
          SymbolGlyph($r('sys.symbol.chevron_backward')).fontSize(21).fontColor(['#087AFF'])
        }
        .id('navigation.back').padding(0).height(44).width(44).backgroundColor(Color.Transparent)
        .accessibilityText($r('app.string.common_back')).onClick(() => this.back?.())
      } else {
        Blank().width(this.trailing ? 80 : 12)
      }
      Text(this.title).fontSize(18).fontWeight(600).textAlign(TextAlign.Center)
        .layoutWeight(1).fontColor($r('app.color.navigation_title')).padding({ top: 10, bottom: 10 })
      if (this.trailing) {
        Button({ type: ButtonType.Normal }) {
          Text(this.trailing).fontSize(15).fontColor('#086BDD').textAlign(TextAlign.Center)
        }
        .constraintSize({ minHeight: 44, maxWidth: '32%' }).padding(8).backgroundColor(Color.Transparent)
        .id(this.trailingID).enabled(this.trailingAvailable).onClick(() => this.more?.())
      } else {
        Blank().width(this.back ? 44 : 12)
      }
    }
    .width('100%').constraintSize({ minHeight: this.top + 48 }).padding({ top: this.top })
    .backgroundColor(Color.White).border({ width: { bottom: 1 }, color: $r('app.color.separator') })
  }
}

import { tr } from '../Localization'

@Component
export struct ChoiceMenu {
  @Require title: Resource
  @Prop options: Resource[] = []
  @Prop selected: number = -1
  @Prop available: boolean = true
  @Require select: (index: number) => void

  @Builder
  private optionMenu() {
    Menu() {
      ForEach(this.options, (label: Resource, index: number) => {
        MenuItem({ content: label }).selected(this.selected === index).selectIcon(true)
          .enabled(this.available).onClick(() => {
            if (this.selected !== index) {
              this.select(index)
            }
          })
      }, (label: Resource) => label.id.toString())
    }
  }

  build() {
    Button({ type: ButtonType.Normal }) {
      Row({ space: 8 }) {
        Text(this.title).fontSize(16).layoutWeight(1)
        if (this.selected >= 0 && this.selected < this.options.length) {
          Text(this.options[this.selected]).fontSize(15).textAlign(TextAlign.End)
            .constraintSize({ maxWidth: '48%' }).fontColor('#0769CF')
        }
        SymbolGlyph($r('sys.symbol.chevron_down')).fontSize(14).fontColor(['#0769CF'])
      }.width('100%')
    }.padding(10).width('100%').constraintSize({ minHeight: 44 })
    .backgroundColor('#E8F1FF').borderRadius(9).enabled(this.available).bindMenu(this.optionMenu)
    .accessibilityText(this.title)
    .accessibilityDescription(this.options[this.selected] ? tr(this.options[this.selected]) : '')
  }
}

@Component
export struct Action {
  @Require @Prop label: ResourceStr
  @Prop available: boolean = true
  @Prop filled: boolean = false
  @Prop danger: boolean = false
  @Prop large: boolean = false
  @Prop stretch: boolean = false
  @Require action: () => void

  build() {
    Button({ type: ButtonType.Normal, stateEffect: true }) {
      Text(this.label).fontSize(this.large ? 17 : 15).fontWeight(FontWeight.Medium)
        .fontColor(this.filled ? Color.White : this.danger ? '#D3282A' : '#0769CF')
        .textAlign(TextAlign.Center).wordBreak(WordBreak.BREAK_WORD)
    }
    .width(this.large || this.stretch ? '100%' : 'auto')
    .constraintSize({ minHeight: this.large ? 52 : 44 })
    .padding({ left: 12, right: 12, top: 8, bottom: 8 }).borderRadius(9)
    .backgroundColor(this.filled ? (this.danger ? '#D72930' : '#087AFF') :
      (this.danger ? '#FFEBED' : '#E8F1FF'))
    .enabled(this.available).onClick(this.action)
  }
}

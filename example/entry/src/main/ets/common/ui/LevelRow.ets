@Component
export struct LevelRow {
  @Require label: Resource
  @Prop value: number = 0
  @Prop maximum: number = 100
  @Prop available: boolean = true
  @Require change: (level: number) => void
  @State private narrow: boolean = false

  build() {
    Flex({ direction: this.narrow ? FlexDirection.Column : FlexDirection.Row,
      alignItems: this.narrow ? ItemAlign.Start : ItemAlign.Center }) {
      Text(this.label).fontSize(15).width(this.narrow ? '100%' : '34%')
      Row() {
        Slider({ value: this.value, min: 0, max: this.maximum, step: 1 })
          .layoutWeight(1).height(44).enabled(this.available).accessibilityText(this.label)
          .onChange((value: number) => this.change(Math.round(value)))
        Text(this.value.toString()).fontSize(14).constraintSize({ minWidth: 32 }).textAlign(TextAlign.End)
      }.width(this.narrow ? '100%' : '66%')
    }.width('100%').onAreaChange((_: Area, area: Area) => {
      this.narrow = Number(area.width) < 320 || this.getUIContext().fp2px(16) > this.getUIContext().vp2px(22)
    })
  }
}

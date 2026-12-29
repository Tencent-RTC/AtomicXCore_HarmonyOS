@Component
export struct SwitchItem {
  @Require label: Resource
  @Prop on: boolean = false
  @Prop available: boolean = true
  @Require change: (value: boolean) => void

  build() {
    Flex({ direction: FlexDirection.Row,
      alignItems: ItemAlign.Center, justifyContent: FlexAlign.SpaceBetween }) {
      Text(this.label).fontSize(16).textAlign(TextAlign.Start)
        .flexShrink(1)
      Row() {
        // The whole row is the hit target. The switch only reflects the SDK state.
        Toggle({ type: ToggleType.Switch, isOn: this.on }).hitTestBehavior(HitTestMode.None)
          .selectedColor('#34C759').enabled(this.available)
      }.height(44).justifyContent(FlexAlign.Center).flexShrink(0)
    }
    .width('100%').constraintSize({ minHeight: 44 })
    .accessibilityGroup(true).accessibilityText(this.label).accessibilityChecked(this.on)
    .enabled(this.available).onClick(() => this.change(!this.on))
  }
}

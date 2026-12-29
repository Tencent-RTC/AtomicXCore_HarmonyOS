@Component
export struct LiveIDField {
  @Link value: string
  @Link error: string
  fieldID: string = 'room.liveID'
  placeholder: Resource = $r('app.string.common_enter_live_id')
  @Require submit: () => void

  build() {
    TextInput({ text: this.value, placeholder: this.placeholder })
      .enableKeyboardOnFocus(false)
      .id(this.fieldID).fontSize(16).constraintSize({ minHeight: 48 }).borderRadius(9)
      .accessibilityText(this.placeholder).enterKeyType(EnterKeyType.Go)
      .cancelButton({ style: CancelButtonStyle.INPUT })
      .onChange((value: string) => {
        if (value !== this.value) {
          this.value = value
          this.error = ''
        }
      }).onSubmit(() => this.submit())
  }
}

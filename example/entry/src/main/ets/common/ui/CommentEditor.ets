import { Action } from './Action'
import { ErrorText } from './ErrorText'

@Component
export struct CommentEditor {
  @Prop text: string = ''
  @Prop muted: boolean = false
  @Prop busy: boolean = false
  @Prop sent: boolean = false
  @Prop error: string = ''
  @Prop available: boolean = true
  @Require edit: (value: string) => void
  @Require send: () => void

  build() {
    Column({ space: 8 }) {
      TextInput({ text: this.text, placeholder: $r('app.string.barrage_input') }).id('barrage.input')
        .enableKeyboardOnFocus(false)
        .constraintSize({ minHeight: 48 }).borderRadius(8).fontSize(16).enterKeyType(EnterKeyType.Send)
        .enabled(!this.muted)
        .onChange((value: string) => {
          if (value !== this.text) {
            this.edit(value)
          }
        }).onSubmit(this.send)
      if (this.sent) {
        Text($r('app.string.barrage_sent')).fontSize(14)
      }
      ErrorText({ message: this.error })
      Action({ label: this.busy ? $r('app.string.room_feature_working') : $r('app.string.barrage_send'),
        available: this.available, filled: true, stretch: true, action: this.send })
        .width('100%').id('barrage.send')
    }.width('100%')
  }
}

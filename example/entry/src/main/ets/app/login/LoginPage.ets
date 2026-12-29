import { Action } from '../../common/ui/Action'
import { ErrorText } from '../../common/ui/ErrorText'

@Component
export struct LoginPage {
  @StorageProp('safeTop') private top: number = 0
  @StorageProp('safeBottom') private bottom: number = 0
  @Prop userID: string = ''
  @Prop busy: boolean = false
  @Prop error: string = ''
  @Require edit: (input: string) => void
  @Require submit: () => void

  private submitLogin(): void {
    if (!this.busy) {
      this.getUIContext().getFocusController().clearFocus()
      this.submit()
    }
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        Text($r('app.string.login_app_title')).fontSize(30).fontWeight(FontWeight.Bold)
          .textAlign(TextAlign.Center).fontColor($r('app.color.title'))
        Text($r('app.string.login_subtitle')).fontSize(17).fontColor($r('app.color.secondary'))
          .textAlign(TextAlign.Center).margin({ bottom: 18 })
        TextInput({ text: this.userID, placeholder: $r('app.string.login_user_id_placeholder') })
          .enableKeyboardOnFocus(false)
          .fontSize(17).backgroundColor(Color.White).border({ width: 1, color: '#D5DAE1', radius: 9 })
          .constraintSize({ minHeight: 52 }).cancelButton({ style: CancelButtonStyle.INPUT })
          .accessibilityText($r('app.string.login_user_id_label')).enterKeyType(EnterKeyType.Go)
          .id('login.userID').enabled(!this.busy).onChange((value: string) => {
            if (value !== this.userID) {
              this.edit(value)
            }
          }).onSubmit(() => this.submitLogin())
        Action({ label: this.busy ? $r('app.string.login_signing_in') : $r('app.string.login_sign_in'),
          filled: true, large: true, available: !this.busy, action: () => this.submitLogin() })
          .width('100%').id('login.submit')
        ErrorText({ message: this.error, labelID: 'login.error' })
      }.width('100%').constraintSize({ maxWidth: 520 }).padding({ top: 64 + this.top, bottom: 28 + this.bottom })
    }.width('100%').height('100%').padding({ left: 24, right: 24 }).align(Alignment.Top)
    .backgroundColor(Color.White).id('login.scroll')
  }
}

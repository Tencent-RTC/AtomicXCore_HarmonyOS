import { ComponentContent, promptAction } from '@kit.ArkUI'
import { failure } from '../Localization'

interface ConfirmationOptions {
  message: ResourceStr
  label: Resource
  cancel: () => void
  confirm: () => void
}

@Builder
function confirmationBody(options: ConfirmationOptions) {
  Column({ space: 12 }) {
    Scroll() {
      Text(options.message).fontSize(18).fontWeight(FontWeight.Medium)
        .textAlign(TextAlign.Center).wordBreak(WordBreak.BREAK_WORD)
    }.constraintSize({ maxHeight: 200 })
    Button({ type: ButtonType.Normal }) {
      Text($r('app.string.common_cancel')).fontSize(17).fontColor('#086BDD')
    }.id('confirmation.cancel').width('100%').constraintSize({ minHeight: 44 })
    .backgroundColor(Color.Transparent).onClick(options.cancel)
    Button({ type: ButtonType.Normal }) {
      Text(options.label).fontSize(17).fontColor('#D3282A').textAlign(TextAlign.Center)
    }.id('confirmation.confirm').width('100%').constraintSize({ minHeight: 44 })
    .backgroundColor(Color.Transparent).onClick(options.confirm)
  }.width('90%').constraintSize({ maxWidth: 380 }).backgroundColor(Color.White).borderRadius(24)
  .padding({ top: 24, bottom: 12, left: 20, right: 20 })
}

// Keep the controller with its page so a forced exit can dismiss an unanswered confirmation.
export class Confirmation {
  private dismiss?: () => void

  show(ui: UIContext, message: ResourceStr, label: Resource, confirm: () => void): void {
    if (this.dismiss) {
      return
    }
    const dialog = new promptAction.DialogController()
    // SDK and ability callbacks may arrive outside the dialog's ArkUI scope.
    const dismiss = (): void => ui.runScopedTask(() => dialog.close())
    this.dismiss = dismiss
    const clear = (): void => {
      if (this.dismiss === dismiss) {
        this.dismiss = undefined
      }
    }
    const submit = (): void => {
      if (this.dismiss === dismiss) {
        this.close()
        confirm()
      }
    }
    const prompt = ui.getPromptAction()
    const content = new ComponentContent<ConfirmationOptions>(ui, wrapBuilder(confirmationBody), {
      message: message, label: label, cancel: () => this.close(), confirm: submit
    })
    prompt.openCustomDialogWithController(content, dialog, {
      alignment: DialogAlignment.Center,
      onDidAppear: () => {
        if (this.dismiss !== dismiss) {
          dismiss()
        }
      },
      onWillDisappear: clear,
      onDidDisappear: () => content.dispose()
    }).catch((error: Error) => {
      content.dispose()
      if (this.dismiss === dismiss) {
        clear()
        prompt.showToast({ message: failure(error) })
      }
    })
  }

  close(): void {
    this.dismiss?.()
    this.dismiss = undefined
  }
}

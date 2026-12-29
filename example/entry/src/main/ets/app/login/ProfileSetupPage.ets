import { validNickname } from './LoginState'
import { AvatarPicker, avatars } from './AvatarPicker'
import { UserProfile } from '@tencentcloud/atomicxcore'
import { Action } from '../../common/ui/Action'
import { ErrorText } from '../../common/ui/ErrorText'
import { PageHeader } from '../../common/ui/PageHeader'
import { tr } from '../../common/Localization'

@Component
export struct ProfileSetupPage {
  @StorageProp('safeBottom') private bottom: number = 0
  @Prop busy: boolean = false
  @Prop error: string = ''
  @Require profile: UserProfile
  @Require save: (info: UserProfile) => void
  @State private avatar: string = ''
  @State private nickname: string = ''
  @State private validation: string = ''

  aboutToAppear(): void {
    this.avatar = this.profile.avatarURL?.trim() || avatars[0]
    this.nickname = this.profile.nickname?.trim() || this.randomNickname()
  }

  private randomNickname(): string {
    return tr($r('app.string.profile_nickname_format'), (1000 + Math.floor(Math.random() * 9000)).toString())
  }

  private submitProfile(): void {
    const name = this.nickname.trim()
    if (this.busy) {
      return
    }
    if (!validNickname(name)) {
      this.validation = tr($r('app.string.profile_invalid_nickname'))
      return
    }
    this.validation = ''
    this.nickname = name
    this.getUIContext().getFocusController().clearFocus()
    this.save(new UserProfile(this.profile.userID, name, this.avatar))
  }

  build() {
    Column() {
      PageHeader({ title: $r('app.string.profile_title') })
      Scroll() {
        Column({ space: 18 }) {
          AvatarPicker({ avatar: $avatar }).enabled(!this.busy)
          Row({ space: 10 }) {
            TextInput({ text: this.nickname, placeholder: $r('app.string.profile_nickname_placeholder') })
              .enableKeyboardOnFocus(false)
              .fontSize(17).backgroundColor(Color.White).border({ width: 1, color: '#D5DAE1', radius: 8 })
              .constraintSize({ minHeight: 52 }).cancelButton({ style: CancelButtonStyle.INPUT })
              .layoutWeight(1).id('profile.nickname').enabled(!this.busy)
              .accessibilityText($r('app.string.profile_nickname_label'))
              .onChange((value: string) => {
                this.validation = ''
                this.nickname = value
              }).onSubmit(() => this.submitProfile())
            Button({ type: ButtonType.Normal }) {
              Image($r('app.media.dice')).width(24).height(24)
            }.padding(0).width(44).height(44).id('profile.random').backgroundColor(Color.Transparent)
            .enabled(!this.busy).accessibilityText($r('app.string.profile_random_nickname'))
            .onClick(() => {
              this.validation = ''
              this.nickname = this.randomNickname()
            })
          }
          Action({ label: this.busy ? $r('app.string.profile_saving') : $r('app.string.profile_complete'),
            filled: true, large: true, available: !this.busy, action: () => this.submitProfile() })
            .width('100%').id('profile.complete')
          ErrorText({ message: this.validation || this.error })
        }
        .constraintSize({ maxWidth: 520 }).width('100%').padding({ top: 24, bottom: 28 + this.bottom })
      }
      .width('100%').layoutWeight(1).align(Alignment.Top).padding({ left: 24, right: 24 })
    }.width('100%').height('100%').backgroundColor(Color.White)
  }
}

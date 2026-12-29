import { tr } from '../../common/Localization'

export const avatars: string[] = Array.from({ length: 20 }, (_: number, index: number) =>
  'https://im.sdk.qcloud.com/download/tuikit-resource/avatar/avatar_' + (index + 1).toString() + '.png')

@Component
export struct AvatarPicker {
  @Link avatar: string

  build() {
    Column({ space: 12 }) {
      Image(this.avatar).width(96).height(96).borderRadius(48).backgroundColor('#EDF0F5')
        .accessibilityText($r('app.string.profile_avatar')).id('profile.avatar')
      Scroll() {
        Row({ space: 12 }) {
          ForEach(avatars, (url: string, index: number) => {
            Button({ type: ButtonType.Circle }) {
              Image(url).width(48).height(48).borderRadius(24).backgroundColor('#EDF0F5')
            }
            .width(56).height(56).backgroundColor(Color.White).id('profile.avatar.' + index)
            .border({ width: 2, color: url === this.avatar ? '#087AFF' : Color.Transparent })
            .accessibilityText(tr($r('app.string.profile_avatar_option'), index + 1))
            .accessibilitySelected(url === this.avatar).onClick(() => this.avatar = url)
          }, (url: string) => url)
        }
      }.height(64).width('100%').scrollable(ScrollDirection.Horizontal)
      .accessibilityDescription($r('app.string.profile_avatar_hint'))
    }.width('100%')
  }
}

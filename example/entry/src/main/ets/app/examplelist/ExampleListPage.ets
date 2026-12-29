import { ExampleID, ExampleItem, basicExamples, advancedExamples } from './ExampleCatalog'
import { PageHeader } from '../../common/ui/PageHeader'
import { ErrorText } from '../../common/ui/ErrorText'
import { tr } from '../../common/Localization'

@Component
export struct ExampleListPage {
  @StorageProp('safeBottom') private bottom: number = 0
  @Prop userID: string = ''
  @Prop busy: boolean = false
  @Prop error: string = ''
  @Require open: (id: ExampleID) => void
  @Require logout: () => void

  @Builder
  private exampleSection(heading: Resource, items: ExampleItem[]) {
    Column({ space: 10 }) {
      Text(heading).fontSize(14).fontWeight(FontWeight.Medium).fontColor($r('app.color.secondary'))
        .margin({ left: 14 })
      Column() {
        ForEach(items, (item: ExampleItem, index: number) => {
          if (index > 0) {
            Divider().color($r('app.color.separator')).padding({ left: 58, right: 14 })
          }
          Button({ type: ButtonType.Normal }) {
            Row({ space: 12 }) {
              Image(item.icon).width(32).height(32).padding(6).borderRadius(8)
                .colorFilter([0, 0, 0, 0, 66 / 255, 0, 0, 0, 0, 111 / 255, 0, 0, 0, 0, 200 / 255, 0, 0, 0, 1, 0])
                .backgroundColor($r('app.color.icon_background'))
              Column({ space: 3 }) {
                Text(item.title).fontSize(16).fontWeight(FontWeight.Medium).fontColor($r('app.color.title'))
                Text(item.description).fontSize(13).fontColor($r('app.color.secondary'))
              }.layoutWeight(1).alignItems(HorizontalAlign.Start)
              Image($r('app.media.example_chevron')).width(10).height(14).objectFit(ImageFit.Contain)
            }
            .width('100%').constraintSize({ minHeight: 72 }).padding(14)
          }
          .backgroundColor(Color.White).width('100%').id('example.' + item.id)
          .accessibilityText(tr($r('app.string.home_row_accessibility'), tr(item.title), tr(item.description)))
          .onClick(() => this.open(item.id))
        }, (item: ExampleItem) => item.id)
      }
      .width('100%').border({ width: 1, color: $r('app.color.border'), radius: 12 }).clip(true)
    }.width('100%').alignItems(HorizontalAlign.Start)
  }

  build() {
    Column() {
      PageHeader({ title: $r('app.string.home_title'), trailing: $r('app.string.login_log_out'),
        trailingID: 'exampleList.logout', more: this.logout })
      if (this.error) {
        ErrorText({ message: this.error, inset: 8 })
      }
      Scroll() {
        Column({ space: 24 }) {
          this.exampleSection($r('app.string.home_basic'), basicExamples)
          this.exampleSection($r('app.string.home_advanced'), advancedExamples)
          Text(tr($r('app.string.home_current_account'), this.userID)).fontSize(13)
            .fontColor($r('app.color.secondary')).textAlign(TextAlign.Center)
        }.width('100%').padding({ left: 16, right: 16, top: 16, bottom: 20 + this.bottom })
      }.layoutWeight(1).width('100%').id('exampleList.scrollView')
    }.width('100%').height('100%').enabled(!this.busy).backgroundColor($r('app.color.background'))
  }
}

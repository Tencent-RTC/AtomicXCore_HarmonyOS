import { common } from '@kit.AbilityKit'
import { ExamplePanel } from './ExamplePanel'
import { PageHeader } from './PageHeader'

@Component
export struct VideoPage {
  @Require title: Resource
  @Prop @Watch('syncSystemBars') hasVideo: boolean = false
  @Require back: () => void
  @BuilderParam video: () => void
  @BuilderParam controls: () => void
  @StorageProp('safeTop') private top: number = 0
  @StorageProp('safeBottom') private bottom: number = 0

  aboutToAppear(): void {
    this.syncSystemBars()
  }

  aboutToDisappear(): void {
    this.setVideoBars(false)
  }

  private syncSystemBars(): void {
    this.setVideoBars(this.hasVideo)
  }

  private setVideoBars(video: boolean): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext
    context.eventHub.emit('videoBars', video)
  }

  build() {
    if (this.hasVideo) {
      Stack() {
        this.video()
        Column() {
          Button({ type: ButtonType.Circle }) {
            SymbolGlyph($r('sys.symbol.chevron_backward')).fontSize(21).fontColor([Color.White])
          }.width(44).height(44).backgroundColor('#80000000').margin({ left: 12, top: this.top + 6 })
          .accessibilityText($r('app.string.common_back')).id('video.back').onClick(this.back)
          Blank()
          ExamplePanel() {
            this.controls()
          }
        }.width('100%').height('100%').alignItems(HorizontalAlign.Start)
      }.width('100%').height('100%').backgroundColor(Color.Black)
    } else {
      Column() {
        PageHeader({ title: this.title, back: this.back })
        Scroll() {
          Column({ space: 12 }) {
            this.controls()
          }.padding({ left: 16, right: 16, top: 16, bottom: 16 + this.bottom }).width('100%')
        }.layoutWeight(1).width('100%').align(Alignment.Top)
      }.width('100%').height('100%').backgroundColor(Color.White)
    }
  }
}

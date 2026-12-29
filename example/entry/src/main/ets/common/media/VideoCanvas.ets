import { AtomicLiveView, AtomicLiveViewImpl } from '@tencentcloud/atomicxcore'

@Component
export struct VideoCanvas {
  @Require canvas: AtomicLiveView
  @Require ready: (view: AtomicLiveView) => void
  private bound: boolean = false

  build() {
    Stack() {
      AtomicLiveViewImpl({ view: this.canvas })
    }
    .width('100%').height('100%').backgroundColor(Color.Black).clip(true)
    .onAreaChange((_: Area, area: Area) => {
      if (!this.bound && Number(area.width) > 0 && Number(area.height) > 0) {
        this.bound = true
        this.ready(this.canvas)
      }
    })
  }
}

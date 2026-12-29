@Component
export struct ExamplePanel {
  @StorageProp('safeBottom') private bottom: number = 0
  @StorageProp('windowHeight') private heightVp: number = 800
  @BuilderParam content: () => void

  build() {
    Scroll() {
      Column({ space: 8 }) {
        this.content()
      }.width('100%').padding({ left: 14, right: 14, top: 10, bottom: this.bottom + 10 })
    }
    .width('100%').constraintSize({ maxHeight: this.heightVp * 0.6 })
    .backgroundColor($r('app.color.panel')).borderRadius({ topLeft: 14, topRight: 14 })
  }
}

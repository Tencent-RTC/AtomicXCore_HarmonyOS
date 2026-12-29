export class CommentRow {
  readonly key: string
  name: string
  detail: string

  constructor(name: string, detail: string, index: number) {
    this.key = JSON.stringify([index.toString(), name, detail])
    this.name = name
    this.detail = detail
  }
}

@Component
export struct CommentList {
  @Prop title: ResourceStr = ''
  @Prop @Watch('scrollToLatestComment') items: CommentRow[] = []
  private scroller: Scroller = new Scroller()
  private follow: boolean = true

  private scrollToLatestComment(): void {
    if (this.follow && this.items.length > 0) {
      this.scroller.scrollToIndex(this.items.length - 1, false, ScrollAlign.END)
    }
  }

  build() {
    Column({ space: 4 }) {
      Text(this.title).width('100%').fontSize(15).fontWeight(FontWeight.Medium)
      if (!this.items.length) {
        Text($r('app.string.barrage_empty')).fontSize(15).fontColor($r('app.color.secondary'))
          .width('100%').layoutWeight(1).textAlign(TextAlign.Center)
      }
      List({ scroller: this.scroller, space: 4 }) {
        ForEach(this.items, (item: CommentRow) => {
          ListItem() {
            Column({ space: 2 }) {
              Text(item.name).fontSize(13).fontColor('#525C6F').wordBreak(WordBreak.BREAK_WORD)
              Text(item.detail).fontSize(15).fontColor('#151C28').wordBreak(WordBreak.BREAK_WORD)
            }.width('100%').alignItems(HorizontalAlign.Start)
          }
        }, (item: CommentRow) => item.key)
      }.width('100%').layoutWeight(1).id('barrage.comments').padding(8)
      .visibility(this.items.length ? Visibility.Visible : Visibility.None)
      .onScrollIndex((start: number, end: number) => this.follow = end >= this.items.length - 1)
      .onAppear(() => this.scrollToLatestComment())
    }.width('100%').height('100%')
  }
}

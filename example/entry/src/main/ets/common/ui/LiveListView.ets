import { tr } from '../Localization'
import { Action } from './Action'
import { ErrorText } from './ErrorText'

export class StreamRow {
  liveID: string
  title: string
  owner: string

  constructor(liveID: string, title: string, owner: string) {
    this.liveID = liveID
    this.title = title
    this.owner = owner
  }
}

@Component
export struct LiveListView {
  @StorageProp('safeBottom') private bottom: number = 0
  @Prop rows: StreamRow[] = []
  @Prop loading: boolean = false
  @Prop hasMore: boolean = false
  @Prop error: string = ''
  @Link refreshing: boolean
  @Require refresh: () => void
  @Require retry: () => void
  @Require reportLastVisibleRow: (index: number) => void

  build() {
    Column() {
      if (this.error) {
        Scroll() {
          Column({ space: 8 }) {
            ErrorText({ message: this.error })
            Action({ label: $r('app.string.common_retry'), action: this.retry }).id('liveList.retry')
          }.width('100%').padding({ left: 16, right: 16, top: 12, bottom: 4 })
        }.width('100%').constraintSize({ maxHeight: '40%' })
      }
      Refresh({ refreshing: $$this.refreshing }) {
        List({ space: 12 }) {
          ForEach(this.rows, (room: StreamRow) => {
            ListItem() {
              Column({ space: 6 }) {
                Text(room.title || room.liveID).fontSize(17).fontWeight(FontWeight.Medium)
                Text(room.owner ? tr($r('app.string.live_list_owner_and_id'), room.owner, room.liveID) : room.liveID)
                  .fontSize(14).fontColor('#525866').wordBreak(WordBreak.BREAK_ALL)
              }.width('100%').alignItems(HorizontalAlign.Start).padding(14).backgroundColor(Color.White)
              .borderRadius(10).accessibilityGroup(true)
            }
          }, (room: StreamRow) => JSON.stringify([room.liveID, room.title, room.owner]))
          ListItem() {
            Column({ space: 10 }) {
              if (this.loading) {
                LoadingProgress().width(30).height(30)
                Text($r('app.string.live_list_loading')).fontSize(15).fontColor('#676A74')
              } else if (this.rows.length === 0 && !this.hasMore && !this.error) {
                Text($r('app.string.live_list_empty')).fontSize(17).fontWeight(FontWeight.Medium)
                Text($r('app.string.live_list_try_again_later')).fontSize(14).fontColor('#676A74')
              } else if (!this.hasMore && !this.error) {
                Text($r('app.string.live_list_end_of_list')).fontSize(14).fontColor('#676A74')
              }
            }.width('100%').padding({ top: this.rows.length ? 8 : 100, bottom: 24 + this.bottom })
          }
        }.width('100%').height('100%').padding({ left: 16, right: 16, top: 16 })
        .onScrollIndex((_: number, last: number) => this.reportLastVisibleRow(last))
      }.width('100%').layoutWeight(1).onRefreshing(this.refresh)
    }.width('100%').height('100%')
  }
}

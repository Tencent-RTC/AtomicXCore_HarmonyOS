import { LengthMetrics } from '@kit.ArkUI'
import { Action } from './Action'
import { ErrorText } from './ErrorText'

export class MemberRow {
  userID: string
  name: string
  action: Resource
  selected: boolean

  constructor(userID: string, name: string, action: Resource, selected: boolean = false) {
    this.userID = userID
    this.name = name
    this.action = action
    this.selected = selected
  }
}

@Component
export struct MemberSheet {
  @Prop title: ResourceStr = ''
  @Prop rows: MemberRow[] = []
  @Prop error: string = ''
  @Prop available: boolean = true
  @Prop allowAction: boolean = true
  @Require empty: Resource
  @Require removeLabel: Resource
  @Require change: (userID: string, selected: boolean) => void
  @Require remove: (userID: string) => void
  @BuilderParam footer: () => void = this.noFooter
  @StorageProp('safeBottom') private bottom: number = 0

  @Builder
  private noFooter() {}

  build() {
    Column({ space: 12 }) {
      Text(this.title).fontSize(18).fontWeight(FontWeight.Medium).textAlign(TextAlign.Center)
        .width('100%').padding({ left: 44, right: 44 })
      if (this.error) {
        Scroll() {
          ErrorText({ message: this.error })
        }.constraintSize({ maxHeight: 96 })
      }
      List({ space: 12 }) {
        if (!this.rows.length) {
          ListItem() {
            Text(this.empty).fontSize(16).fontColor($r('app.color.secondary'))
              .width('100%').padding(20).textAlign(TextAlign.Center)
          }
        }
        ForEach(this.rows, (row: MemberRow) => {
          ListItem() {
            Column({ space: 6 }) {
              Text(row.name || row.userID).fontSize(16).fontWeight(FontWeight.Medium)
                .wordBreak(WordBreak.BREAK_ALL)
              if (row.name && row.name !== row.userID) {
                Text(row.userID).fontSize(14).fontColor($r('app.color.secondary')).wordBreak(WordBreak.BREAK_ALL)
              }
              Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(10), cross: LengthMetrics.vp(8) } }) {
                Action({ label: row.action, stretch: true, available: this.available && this.allowAction,
                  action: () => this.change(row.userID, row.selected) }).width('112fp').flexGrow(1)
                Action({ label: this.removeLabel, stretch: true, danger: true, available: this.available,
                  action: () => this.remove(row.userID) }).width('112fp').flexGrow(1)
              }.width('100%')
              Divider()
            }.width('100%').alignItems(HorizontalAlign.Start)
          }
        }, (row: MemberRow) => JSON.stringify([row.userID, row.name, row.selected.toString()]))
      }.width('100%').layoutWeight(1).id('memberSheet.list')
      this.footer()
    }.width('100%').height('100%').padding({ top: 24, left: 16, right: 16, bottom: this.bottom + 16 })
  }
}

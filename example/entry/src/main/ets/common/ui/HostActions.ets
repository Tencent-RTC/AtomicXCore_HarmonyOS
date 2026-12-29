import { LengthMetrics } from '@kit.ArkUI'
import { Action } from './Action'

@Component
export struct HostActions {
  @Require @Prop label: Resource
  @Prop alternative?: Resource = undefined
  @Prop status: string = ''
  @Prop available: boolean = true
  @Require action: (accept: boolean) => void

  build() {
    Column({ space: 8 }) {
      if (this.status) {
        Text(this.status).fontSize(15).textAlign(TextAlign.Center).wordBreak(WordBreak.BREAK_WORD)
      }
      Flex({ wrap: FlexWrap.Wrap, space: { main: LengthMetrics.vp(8), cross: LengthMetrics.vp(8) } }) {
        Action({ label: this.label, available: this.available, filled: true, stretch: true,
          action: () => this.action(true) }).flexBasis(150).flexGrow(1).id('host.action')
        if (this.alternative) {
          Action({ label: this.alternative, available: this.available, stretch: true,
            action: () => this.action(false) }).flexBasis(150).flexGrow(1).id('host.alternative')
        }
      }.width('100%')
    }.width('100%')
  }
}

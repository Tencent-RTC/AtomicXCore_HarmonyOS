import { tr } from '../Localization'

@Component
export struct BattleCountdown {
  @Require @Prop endSeconds: number
  @State private time: string = ''
  private timer: number = -1

  aboutToAppear(): void {
    this.timer = setInterval(() => this.refreshTime(), 1000)
    this.refreshTime()
  }

  private refreshTime(): void {
    const left = Math.max(0, this.endSeconds - Math.floor(Date.now() / 1000))
    this.time = Math.floor(left / 60).toString().padStart(2, '0') + ':' + (left % 60).toString().padStart(2, '0')
    if (left === 0) clearInterval(this.timer)
  }

  aboutToDisappear(): void {
    clearInterval(this.timer)
  }

  build() {
    Text(tr($r('app.string.battle_countdown'), this.time)).id('battle.time').fontSize(17)
  }
}

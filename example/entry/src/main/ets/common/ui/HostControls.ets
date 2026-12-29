import { Action } from './Action'
import { LiveIDLabel } from './LiveIDLabel'

export enum HostPhase {
  preparing,
  ready,
  starting,
  live,
  failed
}

@Component
export struct HostControls {
  @Prop phase: HostPhase = HostPhase.preparing
  @Prop automatic: boolean = false
  @Prop showID: boolean = true
  @Require liveID: string
  @Require onStart: () => void
  @Require onRetry: () => void
  @Require onExit: () => void

  build() {
    Column({ space: 8 }) {
      if (this.showID) {
        LiveIDLabel(this.liveID, 'host.liveID')
      }
      if (this.phase === HostPhase.failed) {
        Action({ label: $r('app.string.common_retry'), filled: true, large: true, action: this.onRetry })
          .width('100%').id('host.retry')
      } else if (!this.automatic) {
        if (this.phase === HostPhase.live || this.phase === HostPhase.starting) {
          Action({ label: this.phase === HostPhase.live ? $r('app.string.start_live_end') :
            $r('app.string.start_live_cancel_start'), filled: true, large: true, danger: true, action: this.onExit })
            .width('100%').id('startLive.stop')
        } else {
          Action({ label: $r('app.string.start_live_start'), filled: true, large: true,
            available: this.phase === HostPhase.ready, action: this.onStart }).width('100%').id('startLive.start')
        }
      } else if (this.phase !== HostPhase.live) {
        LoadingProgress().height(36).width(36).accessibilityText($r('app.string.start_live_starting'))
      }
    }.width('100%')
  }
}

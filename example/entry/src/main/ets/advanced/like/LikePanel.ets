import { systemDateTime } from '@kit.BasicServicesKit'
import { LikeListener, LikeState, LikeStore, LiveUserInfo } from '@tencentcloud/atomicxcore'
import { LiveRoom } from '../../common/LiveRoom'
import { failure, tr } from '../../common/Localization'
import { Action } from '../../common/ui/Action'
import { ErrorText } from '../../common/ui/ErrorText'

// Only the send deadline is shared between rooms.
let nextSendTime: number = 0

@Component
export struct LikePanel {
  @ObjectLink @Watch('sendPendingLikes') room: LiveRoom
  @State private state: LikeState = new LikeState()
  @State private pending: number = 0
  @State private sending: boolean = false
  @State private latest: string = ''
  @State private error: string = ''
  private store?: LikeStore
  private listener: LikeListener = new LikeListener()
  private timer: number = -1

  aboutToAppear(): void {
    this.store = LikeStore.create(this.room.liveID)
    this.state = this.store.likeState
    this.listener.onReceiveLikesMessage = (liveID: string, _: number, sender: LiveUserInfo) => {
      if (this.store && liveID === this.room.liveID) {
        const name = sender.userName || sender.userID
        this.latest = name ? tr($r('app.string.like_received'), name) : tr($r('app.string.like_unknown'))
      }
    }
    this.store.addLikeListener(this.listener)
    this.room.onStop = () => this.stopLikes()
  }

  private stopLikes(): void {
    clearTimeout(this.timer)
    this.pending = 0
    this.store?.removeLikeListener(this.listener)
    this.store = undefined
    this.state = new LikeState()
  }

  private async sendPendingLikes(): Promise<void> {
    if (!this.store || !this.room.available || !this.pending || this.sending || this.timer !== -1) {
      return
    }
    const now = systemDateTime.getUptime(systemDateTime.TimeType.STARTUP)
    if (now < nextSendTime) {
      this.timer = setTimeout(() => {
        this.timer = -1
        this.sendPendingLikes()
      }, nextSendTime - now)
      return
    }
    const count = this.pending
    this.pending = 0
    this.sending = true
    nextSendTime = now + 6000
    try {
      await this.store.sendLike(count)
      if (this.store) {
        this.error = ''
      }
    } catch (err) {
      if (this.store) {
        this.error = failure(err as Error)
      }
    } finally {
      if (this.store) {
        this.sending = false
        // Only new taps remain. Failed batches are not retried.
        this.sendPendingLikes()
      }
    }
  }

  build() {
    Column({ space: 14 }) {
      Text(tr($r('app.string.like_total'), this.state.totalLikeCount)).fontSize(24)
        .fontWeight(FontWeight.Medium).textAlign(TextAlign.Center).id('like.total')
      Action({ label: this.pending ? tr($r('app.string.like_pending'), this.pending) : $r('app.string.like_send'),
        filled: true, large: true, available: this.room.available, action: () => {
          this.pending++
          this.sendPendingLikes()
        } }).width('100%').id('like.send')
      if (this.sending) {
        LoadingProgress().width(28).height(28)
      }
      if (this.latest) {
        Text(this.latest).fontSize(15).id('like.latest')
      }
      ErrorText({ message: this.error })
    }.width('100%')
  }
}

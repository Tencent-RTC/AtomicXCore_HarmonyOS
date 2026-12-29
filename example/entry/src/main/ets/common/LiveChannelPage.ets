import { AtomicPlayer, PlayerListener } from '@tencentcloud/atomicxcore'
import { ExampleRoute } from '../app/ExampleRoute'
import { titleOf } from '../app/examplelist/ExampleCatalog'
import { liveIDError } from './LiveID'
import { LiveRoom } from './LiveRoom'
import { failure } from './Localization'
import { playerEvents } from './media/PlayerEvents'
import { Action } from './ui/Action'
import { ErrorText } from './ui/ErrorText'
import { LiveIDField } from './ui/LiveIDField'
import { PageHeader } from './ui/PageHeader'

enum ChannelPhase {
  idle, joining, joined
}

@Component
export struct LiveChannelPage {
  @Require route: ExampleRoute
  @BuilderParam feature: (room: LiveRoom) => void
  fillRoom: boolean = false
  startHost?: () => void
  @StorageProp('safeBottom') private bottom: number = 0
  @StorageProp('foreground') @Watch('syncRoomVisibility') private foreground: boolean = false
  @State private liveID: string = ''
  @State private phase: ChannelPhase = ChannelPhase.idle
  @State private error: string = ''
  private room?: LiveRoom
  private player?: AtomicPlayer
  private listener?: PlayerListener

  aboutToAppear(): void {
    this.route.onInvalidate = () => this.leaveChannel()
  }

  private syncRoomVisibility(): void {
    if (this.room) {
      this.room.foreground = this.foreground
    }
  }

  private async joinChannel(): Promise<void> {
    if (this.player || !this.route.active || !this.foreground) {
      return
    }
    this.liveID = this.liveID.trim()
    this.error = liveIDError(this.liveID)
    if (this.error) {
      return
    }
    this.getUIContext().getFocusController().clearFocus()
    this.phase = ChannelPhase.joining
    const player = new AtomicPlayer()
    this.player = player
    this.listener = playerEvents($r('app.string.channel_error'), (message: string) => {
      if (this.player === player) {
        this.leaveChannel(message)
      }
    })
    player.addListener(this.listener)
    try {
      await player.joinChannel(this.liveID)
      if (this.player === player) {
        this.room = new LiveRoom(this.liveID, this.route.userID, this.foreground)
        this.phase = ChannelPhase.joined
      }
    } catch (err) {
      if (this.player === player) {
        this.leaveChannel(failure(err as Error, $r('app.string.watch_live_join_failed')))
      }
    }
  }

  private leaveChannel(message: string = ''): void {
    this.player?.removeListener(this.listener)
    this.room?.stop()
    this.room = undefined
    this.player?.leaveChannel()
    this.player = undefined
    this.listener = undefined
    if (this.route.active) {
      this.phase = ChannelPhase.idle
      this.error = message
    }
  }

  build() {
    Column() {
      PageHeader({ title: titleOf(this.route.id), back: () => this.route.close() })
      if (this.phase === ChannelPhase.joined && this.room && this.fillRoom) {
        Column() {
          this.feature(this.room)
        }.width('100%').layoutWeight(1).padding({ left: 16, right: 16, top: 12, bottom: 12 + this.bottom })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            if (this.phase === ChannelPhase.joined && this.room) {
              this.feature(this.room)
            } else {
              if (this.startHost) {
                Action({ label: $r('app.string.gift_host_start'), large: true,
                  available: this.phase === ChannelPhase.idle, action: this.startHost }).width('100%').id('gift.host')
              }
              LiveIDField({ value: $liveID, error: $error,
                submit: () => this.joinChannel() }).enabled(this.phase === ChannelPhase.idle)
              ErrorText({ message: this.error })
              Action({ label: this.phase === ChannelPhase.joining ? $r('app.string.co_guest_entering') :
                this.startHost ? $r('app.string.gift_viewer') : $r('app.string.watch_live_join_room'),
                filled: true, large: true, available: this.phase === ChannelPhase.idle,
                action: () => this.joinChannel() })
                .width('100%').id('channel.join')
            }
          }.width('100%').padding({ left: 16, right: 16, top: 16, bottom: 20 + this.bottom })
        }.layoutWeight(1).width('100%').align(Alignment.Top)
      }
    }.height('100%').width('100%').backgroundColor(Color.White)
  }
}

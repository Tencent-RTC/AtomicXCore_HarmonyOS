import { AtomicLiveController, AtomicLiveView, AtomicLiveViewType, AtomicPlayer,
  PlayerListener, PlayerPlaybackStatus, PlayerState } from '@tencentcloud/atomicxcore'
import { ExampleRoute } from '../../app/ExampleRoute'
import { liveIDError } from '../../common/LiveID'
import { playerEvents } from '../../common/media/PlayerEvents'
import { VideoCanvas } from '../../common/media/VideoCanvas'
import { Action } from '../../common/ui/Action'
import { ErrorText } from '../../common/ui/ErrorText'
import { LiveIDField } from '../../common/ui/LiveIDField'
import { LiveIDLabel } from '../../common/ui/LiveIDLabel'
import { VideoPage } from '../../common/ui/VideoPage'

@Component
export struct WatchLivePage {
  @Require route: ExampleRoute
  @StorageProp('foreground') @Watch('syncPlaybackVolume') private foreground: boolean = false
  @State private liveID: string = ''
  @State private error: string = ''
  @State private view?: AtomicLiveView = undefined
  @State private playback?: PlayerState = undefined
  private player?: AtomicPlayer
  private listener?: PlayerListener

  aboutToAppear(): void {
    this.route.onInvalidate = () => this.stopPlay()
  }

  private handlePlayButtonTap(): void {
    if (this.view) {
      this.stopPlay()
      return
    }
    this.liveID = this.liveID.trim()
    this.error = liveIDError(this.liveID)
    if (!this.error && this.route.active) {
      this.getUIContext().getFocusController().clearFocus()
      this.view = new AtomicLiveView(AtomicLiveController.create(AtomicLiveViewType.playView))
    }
  }

  private startPlay(view: AtomicLiveView): void {
    if (this.view !== view || this.player || !this.route.active) {
      return
    }
    const player = new AtomicPlayer()
    this.player = player
    player.setView(view)
    this.playback = player.getState()
    this.listener = playerEvents($r('app.string.watch_live_playback_failed'), (message: string) => {
      if (this.player === player) {
        this.stopPlay(message)
      }
    })
    player.addListener(this.listener)
    player.startPlay('livekit://liveid=' + this.liveID)
    if (!this.foreground) {
      player.setVolume(0)
    }
  }

  private syncPlaybackVolume(): void {
    this.player?.setVolume(this.foreground ? 100 : 0)
  }

  private stopPlay(message: string = ''): void {
    this.player?.removeListener(this.listener)
    this.playback = undefined
    this.player?.stopPlay()
    // The native player keeps the last volume for this liveID after stopPlay.
    if (!this.foreground) {
      this.player?.setVolume(100)
    }
    this.player = undefined
    this.listener = undefined
    if (this.route.active) {
      this.view = undefined
      this.error = message
    }
  }

  @Builder
  private videoSurface() {
    if (this.view) {
      VideoCanvas({ canvas: this.view, ready: (view: AtomicLiveView) => this.startPlay(view) })
    }
  }

  @Builder
  private playbackControls() {
    if (this.view) {
      LiveIDLabel(this.liveID, 'watchLive.liveID')
    } else {
      LiveIDField({ value: $liveID, error: $error, fieldID: 'watchLive.liveID',
        submit: () => this.handlePlayButtonTap() })
    }
    if (this.view && this.playback?.playbackStatus !== PlayerPlaybackStatus.PLAYING) {
      Text($r('app.string.watch_live_loading_video')).fontSize(15)
    }
    ErrorText({ message: this.error })
    Action({ label: this.view ? $r('app.string.play_stop') : $r('app.string.play_start'),
      filled: true, large: true, action: () => this.handlePlayButtonTap() }).width('100%').id('watchLive.play')
  }

  build() {
    VideoPage({ title: $r('app.string.home_watch_live_title'), hasVideo: !!this.view, back: () => this.route.close(),
      video: () => { this.videoSurface() }, controls: () => { this.playbackControls() } })
  }
}

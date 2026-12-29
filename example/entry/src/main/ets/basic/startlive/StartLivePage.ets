import { common } from '@kit.AbilityKit'
import { AtomicLiveController, AtomicLiveView, AtomicLiveViewType, AtomicPusher, DeviceStore, KickedOutReason,
  PusherCode, PusherConnectState, PusherInfo, PusherListener, PusherState } from '@tencentcloud/atomicxcore'
import { titleOf } from '../../app/examplelist/ExampleCatalog'
import { ExampleRoute } from '../../app/ExampleRoute'
import { CaptureSession } from '../../common/CaptureSession'
import { hostLiveID } from '../../common/LiveID'
import { LiveRoom } from '../../common/LiveRoom'
import { tr } from '../../common/Localization'
import { VideoCanvas } from '../../common/media/VideoCanvas'
import { CaptureFeedback } from '../../common/ui/CaptureFeedback'
import { Confirmation } from '../../common/ui/Confirmation'
import { ErrorText } from '../../common/ui/ErrorText'
import { HostControls, HostPhase } from '../../common/ui/HostControls'
import { VideoPage } from '../../common/ui/VideoPage'

@Component
export struct StartLivePage {
  @Require route: ExampleRoute
  @BuilderParam feature?: (room: LiveRoom) => void
  showRoomID: boolean = true
  @StorageProp('foreground') @Watch('syncCapture') private foreground: boolean = false
  @State private phase: HostPhase = HostPhase.preparing
  @State private error: string = ''
  @State private view?: AtomicLiveView = undefined
  private room?: LiveRoom
  @State private capture: CaptureSession = new CaptureSession()
  @State @Watch('handlePushState') private push?: PusherState = undefined
  private liveID: string = ''
  private pusher?: AtomicPusher
  private listener?: PusherListener
  private confirmation: Confirmation = new Confirmation()

  aboutToAppear(): void {
    this.liveID = hostLiveID(this.route.userID)
    this.route.onBack = () => this.confirmExit()
    this.route.onInvalidate = () => this.stopLive()
    this.preparePreview()
  }

  private preparePreview(message: string = ''): void {
    this.error = message
    this.phase = HostPhase.preparing
    this.view = new AtomicLiveView(AtomicLiveController.create(AtomicLiveViewType.pushView))
  }

  private startPreview(view: AtomicLiveView): void {
    if (view !== this.view || !this.route.active) {
      return
    }
    this.pusher = AtomicPusher.shared()
    this.pusher.setView(view)
    this.push = this.pusher.getState()
    const devices = DeviceStore.shared()
    this.capture = new CaptureSession()
    this.capture.openLocalCamera = () => devices.openLocalCamera(true)
    this.capture.openLocalMicrophone = () => devices.openLocalMicrophone()
    this.capture.acquire(this.getUIContext().getHostContext() as common.UIAbilityContext, true, true)
    this.syncCapture()
  }

  private async syncCapture(): Promise<void> {
    const capture = this.capture
    if (this.room) {
      this.room.foreground = this.foreground
    }
    if (!this.foreground) {
      capture.suspend()
      return
    }
    await capture.resume()
    if (!capture.active || !capture.ownsDevices || this.phase !== HostPhase.preparing) {
      return
    }
    if (capture.cameraError && capture.micError) {
      this.stopLive()
      this.phase = HostPhase.failed
      return
    }
    this.phase = HostPhase.ready
    if (this.feature) {
      this.startPush()
    }
  }

  private startPush(): void {
    if (!this.pusher || this.phase !== HostPhase.ready || !this.capture.active) {
      return
    }
    this.error = ''
    this.phase = HostPhase.starting
    const listener = new PusherListener()
    listener.pusherError = (code: PusherCode, message: string) => {
      if (this.listener === listener && code !== PusherCode.OK) {
        this.error = tr($r('app.string.start_live_start_failed'), code, message)
        if (this.phase === HostPhase.starting && code !== PusherCode.ERROR_UPDATE_CONFIG_REQUEST_FAILED) {
          this.handlePushEnded(listener, this.error)
        }
      }
    }
    listener.liveEnded = () => this.handlePushEnded(listener)
    listener.kickedOut = (_: KickedOutReason, message: string) => this.handlePushEnded(listener, message)
    this.listener = listener
    this.pusher.addListener(listener)
    const config = new PusherInfo()
    config.liveID = this.liveID
    config.liveName = tr($r('app.string.start_live_default_title'))
    this.pusher.startPush(config)
  }

  private handlePushState(): void {
    // Loss of room membership can reset the pusher without a liveEnded event.
    if (this.phase === HostPhase.live && this.push?.networkState === PusherConnectState.DISCONNECTED && this.listener) {
      this.handlePushEnded(this.listener)
      return
    }
    const connected = this.push?.networkState === PusherConnectState.CONNECTED &&
      this.push.pusherInfo.liveID === this.liveID
    if (this.phase === HostPhase.starting && connected) {
      if (this.feature) {
        this.room = new LiveRoom(this.liveID, this.route.userID, this.foreground)
      }
      this.phase = HostPhase.live
    } else if (this.room) {
      this.room.connected = connected
    }
  }

  private handlePushEnded(listener: PusherListener, message: string = ''): void {
    if (this.listener !== listener) {
      return
    }
    const wasLive = this.phase === HostPhase.live
    this.stopLive(true)
    if (wasLive) {
      this.route.close()
      return
    }
    this.error = message || tr($r('app.string.start_live_connection_failed'))
    this.phase = this.feature ? HostPhase.failed : HostPhase.preparing
  }

  private stopLive(ended: boolean = false): void {
    this.confirmation.close()
    const onPushStopped = this.room?.onPushStopped
    this.room?.stop()
    this.room = undefined
    this.pusher?.removeListener(this.listener)
    this.push = undefined
    if (this.capture.ownsDevices) {
      if (this.listener && !ended) {
        this.pusher?.stopPush()
      }
      onPushStopped?.()
      this.capture.release()
      this.pusher?.release()
    }
    this.listener = undefined
    this.pusher = undefined
    this.view = undefined
  }

  private confirmExit(): void {
    if (this.feature || !this.listener) {
      this.route.close()
      return
    }
    const current = this.listener
    const live = this.phase === HostPhase.live
    this.confirmation.show(this.getUIContext(), live ? $r('app.string.start_live_end_title') :
      $r('app.string.start_live_cancel_start_title'), live ? $r('app.string.start_live_end') :
      $r('app.string.start_live_cancel_start'), () => {
      if (this.listener === current) {
        this.route.close()
      }
    })
  }

  @Builder
  private videoSurface() {
    if (this.view) {
      VideoCanvas({ canvas: this.view, ready: (view: AtomicLiveView) => this.startPreview(view) })
        .onDisAppear(() => {
          // The old controller must detach before rebinding the same liveID. ArkUI is still rendering here.
          setTimeout(() => {
            if (this.route.active && this.phase === HostPhase.preparing) {
              this.preparePreview(this.error)
            }
          }, 0)
        })
    }
  }

  @Builder
  private pageControls() {
    CaptureFeedback({ cameraError: this.capture.cameraError, micError: this.capture.micError })
    ErrorText({ message: this.error })
    HostControls({ phase: this.phase, liveID: this.liveID, automatic: !!this.feature,
      showID: this.showRoomID,
      onRetry: () => this.preparePreview(), onStart: () => this.startPush(), onExit: () => this.confirmExit() })
    if (this.phase === HostPhase.live && this.room && this.feature) {
      this.feature(this.room)
    }
  }

  build() {
    VideoPage({ title: titleOf(this.route.id), hasVideo: this.phase !== HostPhase.failed,
      back: () => this.confirmExit(),
      video: () => { this.videoSurface() }, controls: () => { this.pageControls() } })
  }
}

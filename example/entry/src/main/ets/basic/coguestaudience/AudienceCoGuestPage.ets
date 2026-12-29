import { common } from '@kit.AbilityKit'
import { AtomicLiveController, AtomicLiveView, AtomicLiveViewType, AtomicPlayer, CoGuestStore, DeviceState,
  DeviceStatus, DeviceStore, GuestListener, LiveSeatListener, LiveSeatStore, NoResponseReason, PlayerListener,
  SeatUserInfo } from '@tencentcloud/atomicxcore'
import { ExampleRoute } from '../../app/ExampleRoute'
import { CaptureSession } from '../../common/CaptureSession'
import { ExampleDataObserver } from '../../common/ExampleDataObserver'
import { CaptureKind } from '../../common/ExampleDeviceOwnership'
import { liveIDError } from '../../common/LiveID'
import { failure, tr } from '../../common/Localization'
import { playerEvents } from '../../common/media/PlayerEvents'
import { VideoCanvas } from '../../common/media/VideoCanvas'
import { Action } from '../../common/ui/Action'
import { CaptureFeedback } from '../../common/ui/CaptureFeedback'
import { CaptureSwitches } from '../../common/ui/CaptureSwitches'
import { ErrorText } from '../../common/ui/ErrorText'
import { LiveIDField } from '../../common/ui/LiveIDField'
import { VideoPage } from '../../common/ui/VideoPage'

enum Phase {
  idle, joining, ready, sending, waiting, cancelling, accepted, connected, leaving
}

@Component
export struct AudienceCoGuestPage {
  @Require route: ExampleRoute
  @StorageProp('foreground') @Watch('syncSeatMedia') private foreground: boolean = false
  @State private phase: Phase = Phase.idle
  @State private liveID: string = ''
  @State private error: string = ''
  @State private view?: AtomicLiveView = undefined
  @State private capture: CaptureSession = new CaptureSession()
  @State private devices?: DeviceState = undefined
  @State private seat?: SeatUserInfo = undefined
  private player?: AtomicPlayer
  private listener?: PlayerListener
  private guest?: CoGuestStore
  private stopObserving?: () => void

  aboutToAppear(): void {
    this.route.onInvalidate = () => this.leaveChannel()
  }

  private async joinChannel(): Promise<void> {
    if (this.player || !this.route.active) {
      return
    }
    this.liveID = this.liveID.trim()
    this.error = liveIDError(this.liveID)
    if (this.error) {
      return
    }
    this.getUIContext().getFocusController().clearFocus()
    this.phase = Phase.joining
    const player = new AtomicPlayer()
    this.player = player
    this.listener = playerEvents($r('app.string.channel_error'), (reason: string) => {
      if (this.player === player) {
        this.leaveChannel(reason)
      }
    })
    player.addListener(this.listener)
    try {
      await player.joinChannel(this.liveID)
      if (this.player === player) {
        this.observeCoGuestSession()
      }
    } catch (err) {
      if (this.player === player) {
        this.leaveChannel(failure(err as Error, $r('app.string.watch_live_join_failed')))
      }
    }
  }

  private observeCoGuestSession(): void {
    this.phase = Phase.ready
    const guest = CoGuestStore.create(this.liveID)
    this.guest = guest
    const seats = LiveSeatStore.create(this.liveID)
    const guestEvents = new GuestListener()
    guestEvents.onGuestApplicationResponded = (accepted: boolean) => {
      if (this.guest === guest && this.hasPendingApplication() && (!accepted || this.phase !== Phase.cancelling)) {
        this.phase = accepted ? Phase.accepted : Phase.ready
        this.error = accepted ? '' : tr($r('app.string.co_guest_rejected'))
      }
    }
    guestEvents.onGuestApplicationNoResponse = (reason: NoResponseReason) => {
      if (this.guest === guest && this.hasPendingApplication()) {
        this.phase = Phase.ready
        this.error = tr(reason === NoResponseReason.TIMEOUT ?
          $r('app.string.co_guest_timed_out') : $r('app.string.co_guest_already_seated'))
      }
    }
    const seatEvents = new LiveSeatListener()
    seatEvents.onLocalCameraClosedByAdmin = () => this.capture.toggleDevice(CaptureKind.camera, false)
    seatEvents.onLocalMicrophoneClosedByAdmin = () => this.capture.toggleDevice(CaptureKind.microphone, false)
    guest.addGuestListener(guestEvents)
    seats.addLiveSeatEventListener(seatEvents)
    const remove = ExampleDataObserver.observe(guest.coGuestState.connected, () => this.handleLocalSeatChange())
    this.stopObserving = () => {
      remove()
      guest.removeGuestListener(guestEvents)
      seats.removeLiveSeatEventListener(seatEvents)
    }
    this.handleLocalSeatChange()
  }

  private hasPendingApplication(): boolean {
    return this.phase === Phase.sending || this.phase === Phase.waiting || this.phase === Phase.cancelling
  }

  private async applyForSeat(): Promise<void> {
    const guest = this.guest
    if (!guest || this.phase !== Phase.ready) {
      return
    }
    this.error = ''
    this.phase = Phase.sending
    try {
      await guest.applyForSeat(-1, 60, '')
      if (guest === this.guest && this.phase === Phase.sending) {
        this.phase = Phase.waiting
      }
    } catch (err) {
      if (guest === this.guest && this.phase === Phase.sending) {
        this.phase = Phase.ready
        this.error = failure(err as Error, $r('app.string.co_guest_apply_failed'))
      }
    }
  }

  private async cancelApplication(): Promise<void> {
    const guest = this.guest
    if (!guest || this.phase !== Phase.waiting) {
      return
    }
    this.phase = Phase.cancelling
    this.error = ''
    try {
      await guest.cancelApplication()
      if (guest === this.guest && this.phase === Phase.cancelling) {
        this.phase = Phase.ready
      }
    } catch (err) {
      if (guest === this.guest && this.phase === Phase.cancelling) {
        this.phase = Phase.waiting
        this.error = failure(err as Error, $r('app.string.co_guest_cancel_failed'))
      }
    }
  }

  private async disconnect(): Promise<void> {
    const guest = this.guest
    if (!guest || !this.seat || this.phase === Phase.leaving) {
      return
    }
    this.phase = Phase.leaving
    this.error = ''
    try {
      await guest.disconnect()
      // Only a connected-list update confirms that the seat was released.
    } catch (err) {
      if (guest === this.guest && this.phase === Phase.leaving && this.seat) {
        this.prepareSeatMedia(false)
        this.error = failure(err as Error, $r('app.string.co_guest_disconnect_failed'))
      }
    }
  }

  private handleLocalSeatChange(): void {
    this.seat = this.guest?.coGuestState.connected.getAllData().find((user: SeatUserInfo) =>
      user.userID === this.route.userID && (!user.liveID || user.liveID === this.liveID))
    if (!this.seat) {
      if (this.phase === Phase.connected || this.phase === Phase.leaving) {
        this.stopSeatMedia()
        this.error = this.phase === Phase.connected ? tr($r('app.string.co_guest_removed_by_host')) : ''
        this.phase = Phase.ready
      }
    } else if (this.phase === Phase.ready || this.phase === Phase.cancelling) {
      // A cancelled or unsolicited seat must not turn on local devices.
      this.disconnect()
    } else if (this.phase === Phase.sending || this.phase === Phase.waiting || this.phase === Phase.accepted) {
      this.error = ''
      this.prepareSeatMedia(true)
    }
  }

  private prepareSeatMedia(startCapture: boolean): void {
    this.phase = Phase.connected
    if (this.view || !this.seat) {
      return
    }
    this.view = new AtomicLiveView(AtomicLiveController.create(AtomicLiveViewType.playView))
    const devices = DeviceStore.shared()
    this.capture = new CaptureSession()
    this.capture.openLocalCamera = () => devices.openLocalCamera(true)
    this.capture.openLocalMicrophone = () => devices.openLocalMicrophone()
    this.capture.allowed = (kind: CaptureKind) => this.phase === Phase.connected && !!this.seat &&
      (kind === CaptureKind.camera ? this.seat.allowOpenCamera : this.seat.allowOpenMicrophone)
    this.capture.acquire(this.getUIContext().getHostContext() as common.UIAbilityContext,
      startCapture && this.seat.allowOpenCamera, startCapture && this.seat.allowOpenMicrophone)
  }

  private startSeatMedia(view: AtomicLiveView): void {
    if (this.view !== view || !this.player) {
      return
    }
    this.player.setView(view)
    this.devices = DeviceStore.shared().state as DeviceState
    if (this.foreground) {
      this.capture.resume()
    } else {
      this.player.setVolume(0)
    }
  }

  private syncSeatMedia(): void {
    this.player?.setVolume(this.foreground ? 100 : 0)
    if (this.foreground && this.devices) {
      this.capture.resume()
    } else {
      this.capture.suspend()
    }
  }

  private stopSeatMedia(): void {
    this.devices = undefined
    this.capture.release()
    this.view = undefined
  }

  private leaveChannel(reason: string = ''): void {
    this.player?.removeListener(this.listener)
    this.stopObserving?.()
    this.stopObserving = undefined
    if (this.phase === Phase.waiting || this.phase === Phase.sending) {
      this.guest?.cancelApplication().catch(() => {})
    } else if (this.phase === Phase.connected || this.phase === Phase.accepted) {
      this.guest?.disconnect().catch(() => {})
    }
    this.stopSeatMedia()
    this.player?.leaveChannel()
    if (!this.foreground) {
      this.player?.setVolume(100)
    }
    this.player = undefined
    this.listener = undefined
    this.guest = undefined
    this.seat = undefined
    if (this.route.active) {
      this.phase = Phase.idle
      this.error = reason
    }
  }

  @Builder
  private seatControls() {
    if (this.phase === Phase.idle) {
      LiveIDField({ value: $liveID, error: $error, fieldID: 'coGuest.liveID',
        submit: () => this.joinChannel() })
    }
    if (this.phase === Phase.connected && this.devices) {
      CaptureFeedback({ cameraError: this.capture.cameraError, micError: this.capture.micError })
      CaptureSwitches({ cameraOn: this.devices.cameraStatus === DeviceStatus.on,
        microphoneOn: this.devices.microphoneStatus === DeviceStatus.on,
        cameraAvailable: !!this.seat?.allowOpenCamera && !this.capture.cameraBusy,
        microphoneAvailable: !!this.seat?.allowOpenMicrophone && !this.capture.micBusy,
        toggleCamera: (on: boolean) => this.capture.toggleDevice(CaptureKind.camera, on),
        toggleMicrophone: (on: boolean) => this.capture.toggleDevice(CaptureKind.microphone, on) })
    }
    ErrorText({ message: this.error })
    if (this.phase === Phase.idle) {
      Action({ label: $r('app.string.watch_live_join_room'), large: true, filled: true,
        action: () => this.joinChannel() }).width('100%').id('coGuest.join')
    } else if (this.phase === Phase.ready) {
      Action({ label: $r('app.string.co_guest_apply'), large: true, filled: true,
        action: () => this.applyForSeat() }).width('100%').id('coGuest.apply')
    } else if (this.phase === Phase.waiting) {
      Text($r('app.string.co_guest_waiting')).fontSize(15)
      Action({ label: $r('app.string.co_guest_cancel'), large: true,
        action: () => this.cancelApplication() }).width('100%').id('coGuest.cancel')
    } else if (this.phase === Phase.connected) {
      Action({ label: $r('app.string.co_guest_disconnect'), large: true, danger: true,
        action: () => this.disconnect() }).width('100%').id('coGuest.disconnect')
    } else {
      Text(this.phase === Phase.accepted ? $r('app.string.co_guest_accepted') :
        this.phase === Phase.joining ? $r('app.string.co_guest_entering') : $r('app.string.room_feature_working'))
    }
  }

  @Builder
  private videoSurface() {
    if (this.view) {
      VideoCanvas({ canvas: this.view, ready: (view: AtomicLiveView) => this.startSeatMedia(view) })
    }
  }

  build() {
    VideoPage({ title: $r('app.string.home_audience_co_guest_title'), hasVideo: !!this.view,
      back: () => this.route.close(), controls: () => { this.seatControls() }, video: () => { this.videoSurface() } })
  }
}

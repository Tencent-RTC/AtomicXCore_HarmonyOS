import { common } from '@kit.AbilityKit'
import { AtomicLiveController, AtomicLiveView, AtomicLiveViewType, AtomicPusher,
  DeviceState, DeviceStatus, DeviceStore } from '@tencentcloud/atomicxcore'
import { ExampleRoute } from '../app/ExampleRoute'
import { titleOf } from '../app/examplelist/ExampleCatalog'
import { CaptureSession, otherCamera } from './CaptureSession'
import { CaptureKind } from './ExampleDeviceOwnership'
import { VideoCanvas } from './media/VideoCanvas'
import { Action } from './ui/Action'
import { CaptureFeedback } from './ui/CaptureFeedback'
import { VideoPage } from './ui/VideoPage'

@Component
export struct LocalPreview {
  @Require route: ExampleRoute
  @ObjectLink capture: CaptureSession
  useMicrophone: boolean = false
  @Require prepare: () => void
  @Require restore: () => void
  @BuilderParam controls: () => void
  @StorageProp('foreground') @Watch('syncPreview') private foreground: boolean = false
  private view: AtomicLiveView = new AtomicLiveView(AtomicLiveController.create(AtomicLiveViewType.pushView))
  private pusher?: AtomicPusher

  aboutToAppear(): void {
    this.route.onInvalidate = () => this.stopPreview()
  }

  private startPreview(): void {
    if (!this.route.active) {
      return
    }
    this.pusher = AtomicPusher.shared()
    this.pusher.setView(this.view)
    this.prepare()
    const devices = DeviceStore.shared()
    const initial = devices.state.currentCamera
    const front = devices.state.isFrontCamera
    const close = this.capture.closeCamera
    this.capture.closeCamera = () => {
      const state = devices.state
      if (this.capture.ownsDevices && state.cameraStatus === DeviceStatus.on && state.isFrontCamera !== front) {
        const camera = initial.deviceId ? initial : otherCamera(state as DeviceState)
        if (camera) {
          devices.setCurrentCamera(camera)
        }
      }
      close()
    }
    this.capture.acquire(this.getUIContext().getHostContext() as common.UIAbilityContext, true, this.useMicrophone)
    this.syncPreview()
  }

  private syncPreview(): void {
    if (this.foreground) {
      this.capture.resume()
    } else {
      this.capture.suspend()
    }
  }

  private stopPreview(): void {
    if (this.capture.ownsDevices) {
      this.restore()
      this.capture.release()
      this.pusher?.release()
    }
    this.pusher = undefined
  }

  @Builder
  private videoSurface() {
    VideoCanvas({ canvas: this.view, ready: () => this.startPreview() })
  }

  @Builder
  private pageControls() {
    CaptureFeedback({ cameraError: this.capture.cameraError, micError: this.capture.micError })
    if (!this.useMicrophone && this.capture.cameraError) {
      Action({ label: $r('app.string.common_retry'), available: this.foreground && !this.capture.cameraBusy,
        action: () => this.capture.toggleDevice(CaptureKind.camera, true) }).id('beauty.retry')
    }
    if (this.capture.active && (this.useMicrophone || (!this.capture.cameraError && !this.capture.cameraBusy))) {
      this.controls()
    }
  }

  build() {
    VideoPage({ title: titleOf(this.route.id), hasVideo: true, back: () => this.route.close(),
      video: () => { this.videoSurface() }, controls: () => { this.pageControls() } })
  }
}

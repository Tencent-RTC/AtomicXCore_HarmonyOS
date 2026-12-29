import { DeviceError, DeviceState, DeviceStatus, DeviceStore, MirrorType } from '@tencentcloud/atomicxcore'
import { ExampleRoute } from '../../app/ExampleRoute'
import { CaptureSession, otherCamera } from '../../common/CaptureSession'
import { CaptureKind } from '../../common/ExampleDeviceOwnership'
import { LocalPreview } from '../../common/LocalPreview'
import { tr } from '../../common/Localization'
import { Action } from '../../common/ui/Action'
import { CaptureSwitches } from '../../common/ui/CaptureSwitches'
import { ErrorText } from '../../common/ui/ErrorText'
import { LevelRow } from '../../common/ui/LevelRow'
import { SwitchItem } from '../../common/ui/SwitchItem'

@Component
export struct DeviceControlPage {
  @Require route: ExampleRoute
  @State private capture: CaptureSession = new CaptureSession()
  @State private state: DeviceState = new DeviceState()
  private devices: DeviceStore = DeviceStore.shared()
  private restoreSettings?: () => void

  private observeDevices(): void {
    this.state = this.devices.state as DeviceState
    const mirror = this.state.localMirrorType
    const microphone = this.state.microphoneVolume
    const speaker = this.state.speakerVolume
    this.restoreSettings = () => {
      const current = this.state
      this.state = new DeviceState()
      if (current.localMirrorType !== mirror) {
        this.devices.switchMirror(mirror)
      }
      if (current.microphoneVolume !== microphone) {
        this.devices.setMicrophoneVolume(microphone)
      }
      if (current.speakerVolume !== speaker) {
        this.devices.setSpeakerVolume(speaker)
      }
    }

    this.capture.frontCamera = this.state.isFrontCamera
    this.capture.openLocalCamera = () => this.devices.openLocalCamera(this.capture.frontCamera)
    this.capture.closeCamera = () => this.devices.closeLocalCamera()
    this.capture.openLocalMicrophone = () => this.devices.openLocalMicrophone()
    this.capture.closeMicrophone = () => this.devices.closeLocalMicrophone()
  }

  private setCurrentCamera(): void {
    const camera = otherCamera(this.state)
    if (camera && this.capture.active) {
      this.capture.frontCamera = !this.state.isFrontCamera
      this.devices.setCurrentCamera(camera)
    }
  }

  private isMirrored(): boolean {
    return this.state.localMirrorType === MirrorType.enable ||
      (this.state.localMirrorType === MirrorType.auto && this.state.isFrontCamera)
  }

  @Builder
  private pageControls() {
    CaptureSwitches({ cameraOn: this.state.cameraStatus === DeviceStatus.on,
      microphoneOn: this.state.microphoneStatus === DeviceStatus.on,
      cameraAvailable: !this.capture.cameraBusy, microphoneAvailable: !this.capture.micBusy,
      toggleCamera: (on: boolean) => this.capture.toggleDevice(CaptureKind.camera, on),
      toggleMicrophone: (on: boolean) => this.capture.toggleDevice(CaptureKind.microphone, on) })
    Action({ label: $r('app.string.start_live_switch_camera'), available: !!otherCamera(this.state),
      action: () => this.setCurrentCamera() }).id('device.flip')
      .accessibilityDescription(this.state.isFrontCamera ? $r('app.string.device_control_front_camera') :
        $r('app.string.device_control_back_camera'))
    if (this.state.cameraLastError !== DeviceError.noError && !this.capture.cameraError) {
      ErrorText({ message: tr($r('app.string.device_switch_failed'), this.state.cameraLastError) })
    }
    SwitchItem({ label: $r('app.string.start_live_local_mirror'), on: this.isMirrored(),
      available: this.state.cameraStatus === DeviceStatus.on,
      change: (on: boolean) => this.devices.switchMirror(on ? MirrorType.enable : MirrorType.disable) })
      .id('device.mirror')
    LevelRow({ label: $r('app.string.device_control_microphone_volume'), value: this.state.microphoneVolume,
      available: this.state.microphoneStatus === DeviceStatus.on,
      change: (level: number) => this.devices.setMicrophoneVolume(level) }).id('device.micVolume')
    LevelRow({ label: $r('app.string.device_control_speaker_volume'), value: this.state.speakerVolume,
      change: (level: number) => this.devices.setSpeakerVolume(level) }).id('device.speakerVolume')
  }

  build() {
    LocalPreview({ route: this.route, capture: this.capture, useMicrophone: true,
      prepare: () => this.observeDevices(), restore: () => this.restoreSettings?.(),
      controls: () => { this.pageControls() } })
  }
}

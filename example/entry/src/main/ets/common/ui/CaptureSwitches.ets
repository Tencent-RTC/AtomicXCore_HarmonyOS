import { SwitchItem } from './SwitchItem'

@Component
export struct CaptureSwitches {
  @Prop cameraOn: boolean = false
  @Prop microphoneOn: boolean = false
  @Prop cameraAvailable: boolean = true
  @Prop microphoneAvailable: boolean = true
  @Require toggleCamera: (on: boolean) => void
  @Require toggleMicrophone: (on: boolean) => void

  build() {
    Column() {
      SwitchItem({ label: $r('app.string.common_camera'), on: this.cameraOn,
        available: this.cameraAvailable, change: this.toggleCamera }).id('capture.camera')
      SwitchItem({ label: $r('app.string.common_microphone'), on: this.microphoneOn,
        available: this.microphoneAvailable, change: this.toggleMicrophone }).id('capture.microphone')
    }.width('100%')
  }
}

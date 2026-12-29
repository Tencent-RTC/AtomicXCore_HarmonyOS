import { audio } from '@kit.AudioKit'
import { failure } from './Localization'

function hasHeadphones(devices: audio.AudioDeviceDescriptors): boolean {
  return devices.some((device: audio.AudioDeviceDescriptor) =>
    device.deviceType === audio.DeviceType.WIRED_HEADSET || device.deviceType === audio.DeviceType.WIRED_HEADPHONES ||
    device.deviceType === audio.DeviceType.USB_HEADSET || device.deviceType === audio.DeviceType.BLUETOOTH_A2DP ||
    device.deviceType === audio.DeviceType.BLUETOOTH_SCO)
}

// Observe the SDK's audio session without starting a competing renderer or taking audio focus.
@Observed
export class AudioEnvironment {
  headphones: boolean = false
  interrupted: boolean = false
  error: string = ''
  unplugged?: () => void
  private session?: audio.AudioSessionManager
  private routeChanged?: (event: audio.CurrentOutputDeviceChangedEvent) => void
  private sessionChanged?: (event: audio.AudioSessionStateChangedEvent) => void

  start(): void {
    try {
      const manager = audio.getAudioManager()
      const session = manager.getSessionManager()
      this.session = session
      this.sessionChanged = (event: audio.AudioSessionStateChangedEvent) => {
        if (!this.session) {
          return
        }
        switch (event.stateChangeHint) {
          case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_PAUSE:
          case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_STOP:
            this.interrupted = true
            break
          case audio.AudioSessionStateChangeHint.AUDIO_SESSION_STATE_CHANGE_HINT_RESUME:
            this.interrupted = false
            break
        }
      }
      session.on('audioSessionStateChanged', this.sessionChanged)
      this.routeChanged = (event: audio.CurrentOutputDeviceChangedEvent) => {
        if (!this.session) {
          return
        }
        const previous = this.headphones
        this.headphones = hasHeadphones(event.devices)
        if ((previous && !this.headphones) ||
          event.changeReason === audio.AudioStreamDeviceChangeReason.REASON_OLD_DEVICE_UNAVAILABLE ||
          event.recommendedAction === audio.OutputDeviceChangeRecommendedAction.DEVICE_CHANGE_RECOMMEND_TO_STOP) {
          this.unplugged?.()
        }
      }
      session.on('currentOutputDeviceChanged', this.routeChanged)
      const output = manager.getRoutingManager().getPreferredOutputDeviceForRendererInfoSync({
        usage: audio.StreamUsage.STREAM_USAGE_VOICE_COMMUNICATION, rendererFlags: 0
      })
      this.headphones = hasHeadphones(output)
    } catch (err) {
      this.error = failure(err as Error)
    }
  }

  stop(): void {
    const session = this.session
    this.session = undefined
    this.unplugged = undefined
    if (session && this.routeChanged) {
      try {
        session.off('currentOutputDeviceChanged', this.routeChanged)
      } catch (err) {
        this.error = failure(err as Error)
      }
    }
    if (session && this.sessionChanged) {
      try {
        session.off('audioSessionStateChanged', this.sessionChanged)
      } catch (err) {
        this.error = failure(err as Error)
      }
    }
    this.routeChanged = undefined
    this.sessionChanged = undefined
  }
}

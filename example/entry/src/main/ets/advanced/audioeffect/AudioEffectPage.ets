import { AudioChangerType, AudioEffectState, AudioEffectStore, AudioReverbType,
  DeviceState, DeviceStatus, DeviceStore } from '@tencentcloud/atomicxcore'
import { AudioEnvironment } from '../../common/AudioEnvironment'
import { LiveRoom } from '../../common/LiveRoom'
import { ChoiceMenu } from '../../common/ui/ChoiceMenu'
import { ErrorText } from '../../common/ui/ErrorText'
import { LevelRow } from '../../common/ui/LevelRow'
import { SwitchItem } from '../../common/ui/SwitchItem'

const changers: AudioChangerType[] = [
  AudioChangerType.NONE, AudioChangerType.CHILD, AudioChangerType.LITTLE_GIRL,
  AudioChangerType.MAN, AudioChangerType.ETHEREAL
]
const reverbs: AudioReverbType[] = [
  AudioReverbType.NONE, AudioReverbType.KTV, AudioReverbType.METALLIC,
  AudioReverbType.DEEP, AudioReverbType.LOUD
]

@Component
export struct AudioEffectPage {
  @ObjectLink @Watch('syncEarMonitoring') room: LiveRoom
  @Consume('audioEnvironment') @Watch('syncEarMonitoring') environment: AudioEnvironment
  @State @Watch('syncEarMonitoring') private devices: DeviceState = DeviceStore.shared().state as DeviceState
  private store: AudioEffectStore = AudioEffectStore.shared()
  @State @Watch('syncEarMonitoring') private state: AudioEffectState = this.store.audioEffectState
  @State private requested: boolean = false

  aboutToAppear(): void {
    const changer = this.state.audioChangerType
    const reverb = this.state.audioReverbType
    const volume = this.state.earMonitorVolume
    let restoreMonitor = this.state.isEarMonitorOpened
    this.room.onStop = () => {
      restoreMonitor = restoreMonitor && this.canMonitor()
      this.environment.unplugged = undefined
      this.state = new AudioEffectState()
      this.devices = new DeviceState()
    }
    this.room.onPushStopped = () => {
      // Destroying the live scene resets all four settings in AtomicXCore 5.3.6.
      if (changer !== AudioChangerType.NONE) {
        this.store.setAudioChangerType(changer)
      }
      if (reverb !== AudioReverbType.NONE) {
        this.store.setAudioReverbType(reverb)
      }
      if (volume !== 100) {
        this.store.setVoiceEarMonitorVolume(volume)
      }
      if (restoreMonitor) {
        this.store.setVoiceEarMonitorEnable(true)
      }
    }
    this.environment.unplugged = () => this.disableEarMonitoring()
    this.syncEarMonitoring()
  }

  private canMonitor(): boolean {
    return this.room.foreground && !this.environment.interrupted && this.environment.headphones &&
      this.devices.microphoneStatus === DeviceStatus.on
  }

  private disableEarMonitoring(): void {
    if (this.room.active && (this.requested || this.state.isEarMonitorOpened)) {
      this.requested = false
      this.store.setVoiceEarMonitorEnable(false)
    }
  }

  private syncEarMonitoring(): void {
    if (!this.canMonitor() || !this.requested) {
      this.disableEarMonitoring()
    }
  }

  private setVoiceEarMonitorEnable(enable: boolean): void {
    if (this.room.available && this.canMonitor()) {
      this.requested = enable
      this.store.setVoiceEarMonitorEnable(enable)
    }
  }

  build() {
    Column({ space: 6 }) {
      ChoiceMenu({ title: $r('app.string.audio_effect_changer'),
        selected: changers.indexOf(this.state.audioChangerType),
        options: [$r('app.string.audio_effect_original'), $r('app.string.audio_effect_child'),
          $r('app.string.audio_effect_girl'), $r('app.string.audio_effect_man'),
          $r('app.string.audio_effect_ethereal')],
        select: (index: number) => this.store.setAudioChangerType(changers[index]) }).id('audioEffect.changer')
      ChoiceMenu({ title: $r('app.string.audio_effect_reverb'),
        selected: reverbs.indexOf(this.state.audioReverbType),
        options: [$r('app.string.audio_effect_no_reverb'), $r('app.string.audio_effect_ktv'),
          $r('app.string.audio_effect_metallic'), $r('app.string.audio_effect_deep'),
          $r('app.string.audio_effect_loud')],
        select: (index: number) => this.store.setAudioReverbType(reverbs[index]) }).id('audioEffect.reverb')
      SwitchItem({ label: $r('app.string.audio_effect_ear_monitor'), available: this.canMonitor(),
        on: this.requested && this.state.isEarMonitorOpened,
        change: (on: boolean) => this.setVoiceEarMonitorEnable(on) }).id('audioEffect.monitor')
      if (!this.environment.headphones) {
        Text($r('app.string.audio_effect_headphone_hint')).fontSize(14)
      }
      LevelRow({ label: $r('app.string.audio_effect_ear_volume'), value: this.state.earMonitorVolume,
        available: this.canMonitor() && this.requested && this.state.isEarMonitorOpened,
        change: (level: number) => this.store.setVoiceEarMonitorVolume(level) }).id('audioEffect.volume')
      ErrorText({ message: this.environment.error })
    }.width('100%').enabled(this.room.available)
  }
}

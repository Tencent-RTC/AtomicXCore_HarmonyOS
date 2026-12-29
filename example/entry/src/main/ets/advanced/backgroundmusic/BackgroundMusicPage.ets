import { common } from '@kit.AbilityKit'
import { AudioMusicParam, MusicListener, MusicPlayStatus, MusicState, MusicStore } from '@tencentcloud/atomicxcore'
import { AudioEnvironment } from '../../common/AudioEnvironment'
import { LiveRoom } from '../../common/LiveRoom'
import { failure, tr } from '../../common/Localization'
import { copyTrack, DemoTrack, tracks } from '../../common/media/DemoTracks'
import { MusicControls } from '../../common/ui/MusicControls'
import { ErrorText } from '../../common/ui/ErrorText'

// Give repeated starts of the same file distinct IDs so an older native callback cannot match.
let nextMusicID: number = 0

@Component
export struct BackgroundMusicPage {
  @ObjectLink @Watch('handleAudioChange') room: LiveRoom
  @Consume('audioEnvironment') @Watch('handleAudioChange') environment: AudioEnvironment
  @State private state: MusicState = new MusicState()
  @State private selected: number = 0
  @State private activeID: number = 0
  @State private error: string = ''
  @State private path: string = ''
  private store?: MusicStore
  private listener: MusicListener = new MusicListener()

  aboutToAppear(): void {
    this.store = MusicStore.create(this.room.liveID)
    this.state = this.store.musicState
    this.listener.onPlayCompleted = (path: string) => this.handleTrackEnded(path)
    this.listener.onPlayError = (path: string, code: number) => this.handleTrackEnded(path, code)
    this.store.addMusicListener(this.listener)
    this.environment.unplugged = () => this.pauseMusic()
    this.room.onStop = () => this.releaseMusic()
  }

  private async startPlay(): Promise<void> {
    if (!this.store || this.activeID || !this.canPlayMusic()) {
      return
    }
    const id = ++nextMusicID
    this.activeID = id
    this.error = ''
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext
      const path = await copyTrack(context, tracks[this.selected], id)
      if (id !== this.activeID) {
        return
      }
      if (!this.canPlayMusic()) {
        this.stopPlay()
        return
      }
      this.path = path
      const param = new AudioMusicParam()
      param.id = id
      param.path = path
      await this.store.startPlay(param)
    } catch (err) {
      if (id === this.activeID) {
        this.activeID = 0
        this.path = ''
        this.error = failure(err as Error)
      }
    }
  }

  private playStatus(): MusicPlayStatus {
    if (!this.activeID) {
      return MusicPlayStatus.IDLE
    }
    return this.path && this.state.playURL === this.path ? this.state.playStatus : MusicPlayStatus.LOADING
  }

  private handleTrackEnded(path: string, code?: number): void {
    if (this.path && path === this.path && this.state.playStatus !== MusicPlayStatus.LOADING) {
      this.path = ''
      this.activeID = 0
      this.error = code === undefined ? '' : tr($r('app.string.background_music_playback_error'), code)
    }
  }

  private canPlayMusic(): boolean {
    return this.room.available && !this.environment.interrupted
  }

  private handleAudioChange(): void {
    if (!this.room.foreground || this.environment.interrupted) {
      this.pauseMusic()
    }
  }

  private pauseMusic(): void {
    if (this.playStatus() === MusicPlayStatus.PLAYING) {
      this.store?.pausePlay()
    } else if (this.playStatus() === MusicPlayStatus.LOADING) {
      this.stopPlay()
    }
  }

  private handlePlayButtonTap(): void {
    if (this.playStatus() === MusicPlayStatus.PAUSED) {
      this.store?.resumePlay()
    } else if (this.playStatus() === MusicPlayStatus.PLAYING) {
      this.store?.pausePlay()
    } else {
      this.startPlay()
    }
  }

  private stopPlay(): void {
    this.activeID = 0
    if (this.path) {
      this.path = ''
      // 5.3.6 clears the pending start callback on stop. Do not wait for that Promise.
      this.store?.stopPlay()
    }
  }

  private releaseMusic(): void {
    this.environment.unplugged = undefined
    this.store?.removeMusicListener(this.listener)
    this.state = new MusicState()
    this.stopPlay()
    this.store = undefined
  }

  private selectTrack(index: number): void {
    this.stopPlay()
    this.error = ''
    this.selected = index
  }

  build() {
    Column({ space: 6 }) {
      MusicControls({ titles: tracks.map((track: DemoTrack) => track.title), selected: this.selected,
        playing: this.playStatus() === MusicPlayStatus.PLAYING, paused: this.playStatus() === MusicPlayStatus.PAUSED,
        loading: this.playStatus() === MusicPlayStatus.LOADING, progress: this.state.playProgress,
        duration: this.state.totalDuration, volume: this.state.musicVolume,
        select: (index: number) => this.selectTrack(index), playPause: () => this.handlePlayButtonTap(),
        stop: () => this.stopPlay(), seek: (ms: number) => this.store?.seek(ms),
        setVolume: (volume: number) => this.store?.setMusicVolume(volume) })
      ErrorText({ message: this.error || this.environment.error })
    }.width('100%').enabled(this.canPlayMusic())
  }
}

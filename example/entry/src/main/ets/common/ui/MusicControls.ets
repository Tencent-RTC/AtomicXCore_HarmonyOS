import { Action } from './Action'
import { ChoiceMenu } from './ChoiceMenu'
import { LevelRow } from './LevelRow'
import { MusicTimeline } from './MusicTimeline'

@Component
export struct MusicControls {
  @Prop titles: Resource[] = []
  @Prop selected: number = 0
  @Prop playing: boolean = false
  @Prop paused: boolean = false
  @Prop loading: boolean = false
  @Prop progress: number = 0
  @Prop duration: number = 0
  @Prop volume: number = 0
  @Require select: (index: number) => void
  @Require playPause: () => void
  @Require stop: () => void
  @Require seek: (ms: number) => void
  @Require setVolume: (volume: number) => void

  private playLabel(): Resource {
    if (this.loading) {
      return $r('app.string.background_music_loading')
    }
    if (this.playing) {
      return $r('app.string.background_music_pause')
    }
    return this.paused ? $r('app.string.background_music_resume') : $r('app.string.background_music_play')
  }

  build() {
    Column({ space: 6 }) {
      ChoiceMenu({ title: $r('app.string.music_track'), selected: this.selected,
        options: this.titles, select: this.select }).id('backgroundMusic.tracks')
      MusicTimeline({ progress: this.progress, duration: this.duration,
        available: this.playing || this.paused, seek: this.seek })
      Row({ space: 10 }) {
        Action({ label: this.playLabel(), available: !this.loading, filled: true, stretch: true,
          action: this.playPause }).id('backgroundMusic.playPause').layoutWeight(1)
        Action({ label: $r('app.string.background_music_stop'), stretch: true,
          available: this.playing || this.paused || this.loading, action: this.stop })
          .id('backgroundMusic.stop').layoutWeight(1)
      }.width('100%')
      LevelRow({ label: $r('app.string.background_music_volume'), value: this.volume, change: this.setVolume })
        .id('backgroundMusic.volume')
    }.width('100%')
  }
}

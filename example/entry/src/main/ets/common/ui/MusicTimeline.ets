import { tr } from '../Localization'

export function musicTime(milliseconds: number): string {
  const seconds = Math.max(0, Math.floor(milliseconds / 1000))
  return Math.floor(seconds / 60).toString().padStart(2, '0') + ':' + (seconds % 60).toString().padStart(2, '0')
}

@Component
export struct MusicTimeline {
  @Prop progress: number = 0
  @Prop duration: number = 0
  @Prop available: boolean = false
  @Require seek: (ms: number) => void
  @State private dragging?: number = undefined

  build() {
    Column() {
      Slider({ min: 0, value: this.dragging ?? this.progress, max: Math.max(1, this.duration), step: 1 })
        .enabled(this.available && this.duration > 0).id('backgroundMusic.progress').width('100%').height(44)
        .accessibilityText($r('app.string.background_music_progress'))
        .accessibilityDescription(tr($r('app.string.background_music_progress_value'),
          musicTime(this.dragging ?? this.progress), musicTime(this.duration)))
        .onChange((value: number, mode: SliderChangeMode) => {
          if (mode === SliderChangeMode.End || mode === SliderChangeMode.Click) {
            this.dragging = undefined
            this.seek(Math.round(value))
          } else {
            this.dragging = value
          }
        })
      Row() {
        Text(musicTime(this.dragging ?? this.progress)).fontSize(13)
        Blank()
        Text(musicTime(this.duration)).fontSize(13)
      }.width('100%')
    }.width('100%')
  }
}

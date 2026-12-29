import { BaseBeautyState, BaseBeautyStore } from '@tencentcloud/atomicxcore'
import { ExampleRoute } from '../../app/ExampleRoute'
import { CaptureSession } from '../../common/CaptureSession'
import { LocalPreview } from '../../common/LocalPreview'
import { Action } from '../../common/ui/Action'
import { LevelRow } from '../../common/ui/LevelRow'

@Component
export struct BasicBeautyPage {
  @Require route: ExampleRoute
  @State private capture: CaptureSession = new CaptureSession()
  @State private state: BaseBeautyState = new BaseBeautyState()
  private beauty: BaseBeautyStore = BaseBeautyStore.shared()
  private restoreLevels?: () => void

  private observeBeauty(): void {
    this.state = this.beauty.baseBeautyState
    const smooth = this.state.smoothLevel
    const whiteness = this.state.whitenessLevel
    const ruddy = this.state.ruddyLevel
    this.restoreLevels = () => {
      const current = this.state
      this.state = new BaseBeautyState()
      if (current.smoothLevel !== smooth) {
        this.beauty.setSmoothLevel(smooth)
      }
      if (current.whitenessLevel !== whiteness) {
        this.beauty.setWhitenessLevel(whiteness)
      }
      if (current.ruddyLevel !== ruddy) {
        this.beauty.setRuddyLevel(ruddy)
      }
    }
  }

  @Builder
  private pageControls() {
    LevelRow({ label: $r('app.string.basic_beauty_smooth'), value: this.state.smoothLevel, maximum: 9,
      change: (value: number) => this.beauty.setSmoothLevel(value) }).id('beauty.smooth')
    LevelRow({ label: $r('app.string.basic_beauty_whiteness'), value: this.state.whitenessLevel, maximum: 9,
      change: (value: number) => this.beauty.setWhitenessLevel(value) }).id('beauty.whiteness')
    LevelRow({ label: $r('app.string.basic_beauty_ruddy'), value: this.state.ruddyLevel, maximum: 9,
      change: (value: number) => this.beauty.setRuddyLevel(value) }).id('beauty.ruddy')
    Action({ label: $r('app.string.basic_beauty_reset'), action: () => this.beauty.reset() }).id('beauty.reset')
  }

  build() {
    LocalPreview({ route: this.route, capture: this.capture, prepare: () => this.observeBeauty(),
      restore: () => this.restoreLevels?.(), controls: () => { this.pageControls() } })
  }
}

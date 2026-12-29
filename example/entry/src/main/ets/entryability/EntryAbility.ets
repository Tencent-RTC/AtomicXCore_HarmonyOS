import { UIAbility, ConfigurationConstant } from '@kit.AbilityKit'
import { KeyboardAvoidMode, window } from '@kit.ArkUI'
import { setResources } from '../common/Localization'

export default class EntryAbility extends UIAbility {
  private main?: window.Window

  private updateInsets = (): void => {
    if (!this.main) {
      return
    }
    const ui = this.main.getUIContext()
    const system = this.main.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM)
    const nav = this.main.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR)
    const cutout = this.main.getWindowAvoidArea(window.AvoidAreaType.TYPE_CUTOUT)
    AppStorage.setOrCreate('safeTop', ui.px2vp(Math.max(system.topRect.height, cutout.topRect.height)))
    AppStorage.setOrCreate('safeBottom', ui.px2vp(Math.max(system.bottomRect.height, nav.bottomRect.height)))
    AppStorage.setOrCreate('windowHeight', ui.px2vp(this.main.getWindowProperties().windowRect.height))
  }

  private updateBars = (video: boolean): void => {
    const color = video ? '#FFFFFF' : '#202C42'
    this.main?.setWindowSystemBarProperties({
      statusBarColor: '#00000000', navigationBarColor: '#00000000',
      statusBarContentColor: color, navigationBarContentColor: color
    }).catch(() => {
      // The window may already have been removed by the system.
    })
    this.main?.setWindowKeepScreenOn(video).catch(() => {})
  }

  onCreate(): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT)
    } catch {
      // Retain the system appearance when an application override is unavailable.
    }
    setResources(this.context.resourceManager)
    this.context.eventHub.on('videoBars', this.updateBars)
    AppStorage.setOrCreate('foreground', false)
  }

  onWindowStageCreate(stage: window.WindowStage): void {
    try {
      this.main = stage.getMainWindowSync()
      this.main.setWindowLayoutFullScreen(true).catch(() => this.updateInsets())
      this.main.on('avoidAreaChange', this.updateInsets)
      this.main.on('windowSizeChange', this.updateInsets)
    } catch {
      // Fall back to the system's default safe-area layout.
      this.main = undefined
    }
    const current = this.main
    stage.loadContent('pages/Index', (error) => {
      if (error?.code || current !== this.main) {
        return
      }
      this.updateInsets()
      this.updateBars(false)
      this.main?.getUIContext().setKeyboardAvoidMode(KeyboardAvoidMode.RESIZE)
    })
  }

  onForeground(): void {
    AppStorage.setOrCreate('foreground', true)
  }

  onBackground(): void {
    AppStorage.setOrCreate('foreground', false)
  }

  onWindowStageDestroy(): void {
    this.context.eventHub.emit('liveWindowClosed')
    this.main?.off('avoidAreaChange', this.updateInsets)
    this.main?.off('windowSizeChange', this.updateInsets)
    this.main = undefined
  }

  onDestroy(): void {
    this.context.eventHub.emit('liveWindowClosed')
    this.context.eventHub.off('videoBars', this.updateBars)
    setResources(undefined)
  }
}

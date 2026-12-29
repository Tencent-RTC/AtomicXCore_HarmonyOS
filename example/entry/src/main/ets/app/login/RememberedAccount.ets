import { common } from '@kit.AbilityKit'
import { preferences } from '@kit.ArkData'

const LAST_USER = 'LiveAPI.Login.LastUserID'

export class RememberedAccount {
  private prefs?: preferences.Preferences
  private report: (error: Error) => void

  constructor(report: (error: Error) => void) {
    this.report = report
  }

  readUserID(context: common.UIAbilityContext): string {
    try {
      this.prefs = preferences.getPreferencesSync(context, { name: 'LiveAPI' })
      return (this.prefs.getSync(LAST_USER, '') as string).trim()
    } catch (err) {
      this.report(err as Error)
      return ''
    }
  }

  async saveUserID(input: string): Promise<void> {
    const id = input.trim()
    try {
      if (id) {
        this.prefs?.putSync(LAST_USER, id)
      } else {
        this.prefs?.deleteSync(LAST_USER)
      }
      await this.prefs?.flush()
    } catch (err) {
      this.report(err as Error)
    }
  }
}

import { common } from '@kit.AbilityKit'
import { LoginEvent, LoginStatus, LoginStore, UserProfile } from '@tencentcloud/atomicxcore'
import { GenerateTestUserSig } from '../../debug/GenerateTestUserSig'
import { failure, tr } from '../../common/Localization'
import { AccountPage, destination, validUserID } from './LoginState'
import { RememberedAccount } from './RememberedAccount'

@Observed
export class AccountSession {
  page: AccountPage = AccountPage.login
  userID: string = ''
  profile: UserProfile = new UserProfile()
  busy: boolean = false
  error: string = ''
  generation: number = 0
  private store: LoginStore = LoginStore.shared()
  private context?: common.UIAbilityContext
  private remembered?: RememberedAccount
  private unsubscribe?: () => void
  private closeExamples?: () => void
  private cleanupRequired: boolean = false
  private profileTimer: number = -1

  start(context: common.UIAbilityContext, closeExamples: () => void): void {
    this.context = context
    this.closeExamples = closeExamples
    this.unsubscribe = this.store.loginEventEmitter.subscribe(this, (event: LoginEvent) => {
      this.invalidateAccount(tr(event === LoginEvent.KICKED_OFFLINE ?
        $r('app.string.login_kicked_offline') : $r('app.string.login_expired')))
    })
    this.remembered = new RememberedAccount((error: Error) => {
      if (this.context && this.page === AccountPage.login && !this.busy) {
        this.error = failure(error)
      }
    })
    this.userID = this.remembered.readUserID(context)
    if (!AppStorage.get<boolean>('didAutoLogin')) {
      AppStorage.setOrCreate('didAutoLogin', true)
      if (this.userID) {
        this.login()
      }
    }
  }

  stop(): void {
    this.unsubscribe?.()
    this.unsubscribe = undefined
    this.context = undefined
    this.invalidateAccount()
    this.closeExamples = undefined
  }

  private invalidateAccount(reason: string = '', cleanup: boolean = false): void {
    this.generation++
    this.closeExamples?.()
    this.cleanupRequired = cleanup
    // An outstanding login, logout or profile write stays busy until its Promise settles.
    if (this.profileTimer !== -1) {
      this.finishProfileWait()
    }
    this.error = reason
    this.profile = new UserProfile()
    this.page = AccountPage.login
  }

  editUserID(input: string): void {
    this.userID = input
    this.error = ''
    this.remembered?.saveUserID(input)
  }

  async login(): Promise<void> {
    if (this.busy || !this.context || this.page !== AccountPage.login) {
      return
    }
    const id = this.userID.trim()
    if (!validUserID(id)) {
      this.error = tr($r('app.string.login_invalid_user_id'))
      return
    }
    this.editUserID(id)
    if (!GenerateTestUserSig.isConfigured) {
      this.error = tr($r('app.string.login_configuration_required'))
      return
    }

    this.busy = true
    const token = ++this.generation
    let errorKey = $r('app.string.login_failed')
    try {
      if (this.cleanupRequired || this.store.state.loginStatus === LoginStatus.LOGINED) {
        errorKey = $r('app.string.login_log_out_failed')
        await this.store.logout()
        if (token !== this.generation) {
          return
        }
        this.cleanupRequired = false
        errorKey = $r('app.string.login_failed')
      }
      const signature = await GenerateTestUserSig.genTestUserSig(id)
      if (token !== this.generation) {
        return
      }
      if (!signature) {
        this.error = tr($r('app.string.login_signature_failed'))
        return
      }
      await this.store.login(GenerateTestUserSig.SDKAPPID, id, signature, this.context)
      if (token === this.generation) {
        this.waitForProfile()
      }
    } catch (err) {
      if (token === this.generation) {
        this.error = failure(err as Error, errorKey)
      }
    } finally {
      if (this.profileTimer === -1) {
        this.busy = false
      }
    }
  }

  private waitForProfile(): void {
    this.profileTimer = setTimeout(() => {
      this.resolveLoginDestination()
      if (this.profileTimer !== -1) {
        this.invalidateAccount(tr($r('app.string.login_profile_unavailable')), true)
      }
    }, 20000)
    this.resolveLoginDestination()
  }

  resolveLoginDestination(): void {
    if (this.profileTimer === -1) {
      return
    }
    const state = this.store.state
    const info = state.loginUserInfo
    const page = destination(this.userID, state.loginStatus === LoginStatus.LOGINED,
      info?.userID, info?.nickname, info?.avatarURL)
    if (info && page !== AccountPage.login) {
      this.finishProfileWait()
      this.profile = info
      this.page = page
    }
  }

  private finishProfileWait(): void {
    clearTimeout(this.profileTimer)
    this.profileTimer = -1
    this.busy = false
  }

  private matchesAccount(userID: string): boolean {
    const state = this.store.state
    if (state.loginStatus === LoginStatus.LOGINED && this.userID === userID && state.loginUserInfo?.userID === userID) {
      return true
    }
    this.invalidateAccount(tr($r('app.string.login_state_changed')))
    return false
  }

  async setSelfInfo(info: UserProfile): Promise<void> {
    if (this.busy || this.page !== AccountPage.profile || !this.matchesAccount(info.userID)) {
      return
    }
    const token = this.generation
    this.busy = true
    this.error = ''
    try {
      await this.store.setSelfInfo(info)
      if (token === this.generation && this.matchesAccount(info.userID)) {
        this.page = AccountPage.home
      }
    } catch (err) {
      if (token === this.generation) {
        this.error = failure(err as Error, $r('app.string.profile_save_failed'))
      }
    } finally {
      this.busy = false
    }
  }

  async logout(): Promise<void> {
    if (this.busy || this.page !== AccountPage.home) {
      return
    }
    const token = this.generation
    this.error = ''
    this.busy = true
    try {
      await this.store.logout()
      if (token === this.generation) {
        this.invalidateAccount()
      }
    } catch (err) {
      if (token === this.generation) {
        this.error = failure(err as Error, $r('app.string.login_log_out_failed'))
      }
    } finally {
      this.busy = false
    }
  }
}

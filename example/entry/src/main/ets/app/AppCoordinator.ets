import { common } from '@kit.AbilityKit'
import { LoginState, LoginStore, UserProfile } from '@tencentcloud/atomicxcore'
import { Confirmation } from '../common/ui/Confirmation'
import { ExampleID } from './examplelist/ExampleCatalog'
import { ExampleListPage } from './examplelist/ExampleListPage'
import { ExamplePage } from './ExamplePage'
import { ExampleRoute } from './ExampleRoute'
import { AccountSession } from './login/AccountSession'
import { LoginPage } from './login/LoginPage'
import { AccountPage } from './login/LoginState'
import { ProfileSetupPage } from './login/ProfileSetupPage'

@Component
export struct AppCoordinator {
  @State private session: AccountSession = new AccountSession()
  @State @Watch('handleLoginState') private account?: LoginState = undefined
  private context: common.UIAbilityContext = this.getUIContext().getHostContext() as common.UIAbilityContext
  private path: NavPathStack = new NavPathStack()
  private route?: ExampleRoute
  private confirmation: Confirmation = new Confirmation()

  aboutToAppear(): void {
    this.account = LoginStore.shared().state
    this.context.eventHub.on('liveWindowClosed', this.closeWindow)
    this.session.start(this.context, () => this.closeExamples())
  }

  private handleLoginState(): void {
    this.session.resolveLoginDestination()
  }

  aboutToDisappear(): void {
    this.closeWindow()
  }

  private closeWindow = (): void => {
    if (this.account) {
      this.context.eventHub.off('liveWindowClosed', this.closeWindow)
      this.account = undefined
      this.session.stop()
    }
  }

  private closeExamples(): void {
    this.confirmation.close()
    this.getUIContext().getFocusController().clearFocus()
    this.route?.invalidate()
    this.route = undefined
    this.path.clear(false)
    this.context.eventHub.emit('videoBars', false)
  }

  private confirmLogout(): void {
    const token = this.session.generation
    this.confirmation.show(this.getUIContext(), $r('app.string.login_log_out_confirmation'),
      $r('app.string.login_log_out'), () => {
        if (token === this.session.generation) {
          this.session.logout()
        }
      })
  }

  private openExample(id: ExampleID): void {
    if (this.route || this.session.busy || this.session.page !== AccountPage.home) {
      return
    }
    const visit = new ExampleRoute(id, this.session.userID, () => {
      if (this.route === visit) {
        this.route = undefined
        this.path.pop()
      }
    })
    this.route = visit
    this.path.pushPathByName(id, visit)
  }

  @Builder
  private destination(name: string, visit: ExampleRoute) {
    NavDestination() {
      ExamplePage({ visit: visit })
    }.hideTitleBar(true).onBackPressed(() => {
      visit.back()
      return true
    }).onWillDisappear(() => {
      visit.invalidate()
      if (this.route === visit) {
        this.route = undefined
      }
    })
  }

  build() {
    if (this.session.page === AccountPage.login) {
      LoginPage({ userID: this.session.userID, busy: this.session.busy, error: this.session.error,
        edit: (value: string) => this.session.editUserID(value), submit: () => this.session.login() })
    } else if (this.session.page === AccountPage.profile) {
      ProfileSetupPage({ profile: this.session.profile, busy: this.session.busy, error: this.session.error,
        save: (info: UserProfile) => this.session.setSelfInfo(info) })
    } else {
      Navigation(this.path) {
        ExampleListPage({ userID: this.session.userID, busy: this.session.busy, error: this.session.error,
          logout: () => this.confirmLogout(), open: (id: ExampleID) => this.openExample(id) })
      }.mode(NavigationMode.Stack).hideTitleBar(true).navDestination(this.destination)
    }
  }
}

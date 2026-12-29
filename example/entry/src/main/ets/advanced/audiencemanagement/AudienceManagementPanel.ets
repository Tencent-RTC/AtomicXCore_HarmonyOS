import { LiveAudienceListener, LiveAudienceState, LiveAudienceStore, LiveUserInfo } from '@tencentcloud/atomicxcore'
import { ExampleDataObserver } from '../../common/ExampleDataObserver'
import { LiveRoom } from '../../common/LiveRoom'
import { failure, tr } from '../../common/Localization'
import { Action } from '../../common/ui/Action'
import { Confirmation } from '../../common/ui/Confirmation'
import { MemberRow, MemberSheet } from '../../common/ui/MemberSheet'

@Component
export struct AudienceManagementPanel {
  @ObjectLink room: LiveRoom
  @State private audience: LiveAudienceState = new LiveAudienceState()
  @State private rows: MemberRow[] = []
  @State private event: string = ''
  @State private showList: boolean = false
  @State private busy: boolean = false
  @State private error: string = ''
  private store?: LiveAudienceStore
  private listener: LiveAudienceListener = new LiveAudienceListener()
  private confirmation: Confirmation = new Confirmation()
  private unsubscribe: Array<() => void> = []

  aboutToAppear(): void {
    this.store = LiveAudienceStore.create(this.room.liveID)
    this.audience = this.store.liveAudienceState
    this.unsubscribe = [
      ExampleDataObserver.observe(this.audience.audienceList, () => this.refreshRows()),
      ExampleDataObserver.observe(this.audience.messageBannedUserList, () => this.refreshRows())
    ]
    this.listener.onAudienceJoined = (user: LiveUserInfo) =>
      this.event = tr($r('app.string.audience_joined'), user.userName || user.userID)
    this.listener.onAudienceLeft = (user: LiveUserInfo) =>
      this.event = tr($r('app.string.audience_left'), user.userName || user.userID)
    this.store.addLiveAudienceListener(this.listener)
    this.room.onStop = () => this.stopObservingAudience()
    this.refreshRows()
  }

  private stopObservingAudience(): void {
    this.confirmation.close()
    this.showList = false
    this.unsubscribe.forEach((remove: () => void) => remove())
    this.unsubscribe = []
    this.store?.removeLiveAudienceListener(this.listener)
    this.store = undefined
    this.audience = new LiveAudienceState()
  }

  private refreshRows(): void {
    const muted = new Set(this.audience.messageBannedUserList.getAllData().map((user: LiveUserInfo) => user.userID))
    this.rows = this.audience.audienceList.getAllData()
      .filter((user: LiveUserInfo) => !!user.userID.trim() && user.userID !== this.room.userID)
      .map((user: LiveUserInfo) => {
        const isMuted = muted.has(user.userID)
        const action = isMuted ? $r('app.string.audience_unmute') : $r('app.string.audience_mute')
        return new MemberRow(user.userID, user.userName, action, isMuted)
      })
  }

  private isViewer(userID: string): boolean {
    return userID !== this.room.userID &&
      this.audience.audienceList.getAllData().some((user: LiveUserInfo) => user.userID === userID)
  }

  private disableSendMessage(userID: string, isDisable: boolean): void {
    const muted = this.audience.messageBannedUserList.getAllData().some((user: LiveUserInfo) => user.userID === userID)
    if (this.isViewer(userID) && muted !== isDisable) {
      this.runAudienceRequest((store: LiveAudienceStore) => store.disableSendMessage(userID, isDisable))
    }
  }

  private showKickConfirmation(userID: string): void {
    this.confirmation.show(this.getUIContext(), tr($r('app.string.audience_confirm_kick'), userID),
      $r('app.string.audience_kick'), () => {
        if (this.isViewer(userID)) {
          this.runAudienceRequest((store: LiveAudienceStore) => store.kickUserOutOfRoom(userID))
        }
      })
  }

  private async runAudienceRequest(request: (store: LiveAudienceStore) => Promise<void>): Promise<void> {
    if (!this.store || !this.room.available || this.busy) {
      return
    }
    this.busy = true
    this.error = ''
    try {
      await request(this.store)
    } catch (err) {
      if (this.store) {
        this.error = failure(err as Error)
      }
    } finally {
      if (this.store) {
        this.busy = false
      }
    }
  }

  @Builder
  private audienceSheet() {
    MemberSheet({ title: $r('app.string.audience_title'), rows: this.rows, error: this.error,
      available: this.room.available && !this.busy, empty: $r('app.string.audience_empty'),
      removeLabel: $r('app.string.audience_kick'), remove: (id: string) => this.showKickConfirmation(id),
      change: (id: string, muted: boolean) => this.disableSendMessage(id, !muted),
      footer: () => { this.sheetFooter() } })
  }

  @Builder
  private sheetFooter() {
    Action({ label: $r('app.string.common_refresh'), available: this.room.available && !this.busy,
      action: () => this.runAudienceRequest((store: LiveAudienceStore) => store.fetchAudienceList()) })
      .id('audience.refresh')
  }

  build() {
    Column({ space: 8 }) {
      Action({ label: tr($r('app.string.audience_count'), this.audience.audienceCount), stretch: true,
        filled: true, available: this.room.available, action: () => this.showList = true })
        .width('100%').id('audience.list')
        .bindSheet($$this.showList, this.audienceSheet, { height: '70%', mode: SheetMode.EMBEDDED })
      if (this.event) {
        Text(this.event).fontSize(15).id('audience.latestEvent')
      }
    }.width('100%')
  }
}

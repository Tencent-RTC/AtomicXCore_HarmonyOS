import { CoGuestLayoutTemplate, CoGuestStore, DeviceControlPolicy, HostListener, LiveInfo, LiveListState,
  LiveListStore, LiveSeatStore, LiveUserInfo, Role, SeatMode, SeatUserInfo } from '@tencentcloud/atomicxcore'
import { ExampleDataObserver } from '../../common/ExampleDataObserver'
import { LiveRoom } from '../../common/LiveRoom'
import { failure, tr } from '../../common/Localization'
import { Action } from '../../common/ui/Action'
import { ChoiceMenu } from '../../common/ui/ChoiceMenu'
import { Confirmation } from '../../common/ui/Confirmation'
import { ErrorText } from '../../common/ui/ErrorText'
import { MemberRow, MemberSheet } from '../../common/ui/MemberSheet'

interface LayoutChoice {
  template: CoGuestLayoutTemplate
  label: Resource
  capacity: number
}

const layouts: LayoutChoice[] = [
  { template: CoGuestLayoutTemplate.dynamicLayout, label: $r('app.string.co_guest_management_dynamic'), capacity: 8 },
  { template: CoGuestLayoutTemplate.floatLayout, label: $r('app.string.co_guest_management_float'), capacity: 6 },
  { template: CoGuestLayoutTemplate.columnLayout, label: $r('app.string.co_guest_management_column'), capacity: 6 },
  { template: CoGuestLayoutTemplate.gridLayout, label: $r('app.string.co_guest_management_grid'), capacity: 8 }
]

export function currentLayout(info: LiveInfo, liveID: string, confirmedTemplateID?: number): LayoutChoice | undefined {
  if (!liveID) {
    return undefined
  }
  // AtomicPusher does not always populate LiveListStore.currentLive in 5.3.6.
  const id = info.liveID === liveID ? info.seatLayoutTemplateID : confirmedTemplateID
  return layouts.find((choice: LayoutChoice) => choice.template.templateId === id)
}

export function connectedGuests(connected: SeatUserInfo[], liveID: string, hostID: string): SeatUserInfo[] {
  const seen = new Set<string>([hostID])
  return connected.filter((user: SeatUserInfo) => {
    if ((user.liveID && user.liveID !== liveID) || user.role === Role.OWNER ||
      !user.userID.trim() || seen.has(user.userID)) {
      return false
    }
    seen.add(user.userID)
    return true
  })
}

export function pendingApplicants(applicants: LiveUserInfo[], members: SeatUserInfo[], hostID: string,
  resolved: Set<string>): LiveUserInfo[] {
  const seen = new Set<string>(members.map((user: SeatUserInfo) => user.userID))
  seen.add(hostID)
  return applicants.filter((user: LiveUserInfo) => {
    if (!user.userID.trim() || seen.has(user.userID) || resolved.has(user.userID)) {
      return false
    }
    seen.add(user.userID)
    return true
  })
}

@Component
export struct HostCoGuestManagementPanel {
  @ObjectLink room: LiveRoom
  @State private list: LiveListState = LiveListStore.shared().liveState as LiveListState
  @State private requests: MemberRow[] = []
  @State private members: MemberRow[] = []
  @State private showRequests: boolean = false
  @State private showMembers: boolean = false
  @State private confirmedTemplateID?: number = undefined
  @State private busy: boolean = false
  @State private error: string = ''
  private guest?: CoGuestStore
  private seats?: LiveSeatStore
  private events: HostListener = new HostListener()
  private confirmation: Confirmation = new Confirmation()
  private resolved: Set<string> = new Set()
  private unsubscribe: Array<() => void> = []

  aboutToAppear(): void {
    this.guest = CoGuestStore.create(this.room.liveID)
    this.seats = LiveSeatStore.create(this.room.liveID)
    const state = this.guest.coGuestState
    this.unsubscribe = [
      ExampleDataObserver.observe(state.applicants, () => this.refreshGuestLists()),
      ExampleDataObserver.observe(state.connected, () => this.refreshGuestLists())
    ]
    // Host events can precede changes to the applicants list.
    this.events.onGuestApplicationReceived = (user: LiveUserInfo) => {
      this.resolved.delete(user.userID)
      this.refreshGuestLists()
    }
    this.events.onGuestApplicationCancelled = (user: LiveUserInfo) => this.markResolved(user.userID)
    this.events.onGuestApplicationProcessedByOtherHost = (user: LiveUserInfo) => this.markResolved(user.userID)
    this.guest.addHostListener(this.events)
    this.room.onStop = () => this.stopObservingGuests()
    this.refreshGuestLists()
    this.configureSeats()
  }

  private stopObservingGuests(): void {
    this.confirmation.close()
    this.showMembers = false
    this.showRequests = false
    this.unsubscribe.forEach((remove: () => void) => remove())
    this.unsubscribe = []
    this.guest?.removeHostListener(this.events)
    this.guest = undefined
    this.seats = undefined
    this.list = new LiveListState()
  }

  private configureSeats(): void {
    this.runSeatRequest(async (guest: CoGuestStore, seats: LiveSeatStore) => {
      await seats.setSeatMode(SeatMode.APPLY)
      if (this.room.available) {
        await this.setLayoutTemplate(guest, CoGuestLayoutTemplate.dynamicLayout)
      }
    })
  }

  private markResolved(userID: string): void {
    this.resolved.add(userID)
    this.refreshGuestLists()
  }

  private currentGuests(): SeatUserInfo[] {
    const connected = this.guest?.coGuestState.connected.getAllData() ?? []
    return connectedGuests(connected, this.room.liveID, this.room.userID)
  }

  private refreshGuestLists(): void {
    const applicants = this.guest?.coGuestState.applicants.getAllData() ?? []
    this.resolved.forEach((id: string) => {
      if (!applicants.some((user: LiveUserInfo) => user.userID === id)) {
        this.resolved.delete(id)
      }
    })
    const guests = this.currentGuests()
    this.requests = pendingApplicants(applicants, guests, this.room.userID, this.resolved)
      .map((user: LiveUserInfo) => new MemberRow(user.userID, user.userName, $r('app.string.co_guest_host_accept')))
    this.members = guests.map((user: SeatUserInfo) => new MemberRow(user.userID, user.userName,
      user.allowOpenMicrophone ? $r('app.string.co_guest_management_mute') :
        $r('app.string.co_guest_management_unlock'), user.allowOpenMicrophone))
  }

  private currentLayout(): LayoutChoice | undefined {
    return currentLayout(this.list.currentLive, this.room.liveID, this.confirmedTemplateID)
  }

  private isFull(): boolean {
    const layout = this.currentLayout()
    return !!layout && this.members.length >= layout.capacity
  }

  private replyToApplication(userID: string, accept: boolean): void {
    this.refreshGuestLists()
    if (!this.requests.some((row: MemberRow) => row.userID === userID)) {
      return
    }
    if (accept && this.isFull()) {
      this.error = tr($r('app.string.co_guest_host_full'))
      return
    }
    this.runSeatRequest(async (guest: CoGuestStore) => {
      if (accept) {
        await guest.acceptApplication(userID)
      } else {
        await guest.rejectApplication(userID)
      }
      if (this.room.active) {
        this.markResolved(userID)
      }
    })
  }

  private setGuestMuted(userID: string, muted: boolean): void {
    const member = this.currentGuests().find((user: SeatUserInfo) => user.userID === userID)
    if (member?.allowOpenMicrophone === muted) {
      this.runSeatRequest((_: CoGuestStore, seats: LiveSeatStore) => muted ?
        seats.closeRemoteMicrophone(userID) : seats.openRemoteMicrophone(userID, DeviceControlPolicy.UNLOCK_ONLY))
    }
  }

  private confirmRemoval(userID?: string): void {
    const ids = userID ? [userID] : this.currentGuests().map((user: SeatUserInfo) => user.userID)
    if (!ids.length) {
      return
    }
    const message = userID ? tr($r('app.string.guest_confirm_remove'), userID) :
      tr($r('app.string.guest_confirm_all'), ids.length)
    this.confirmation.show(this.getUIContext(), message, userID ? $r('app.string.co_guest_management_remove') :
      $r('app.string.co_guest_management_disconnect_all'), () => this.removeGuests(ids))
  }

  private removeGuests(ids: string[]): void {
    this.runSeatRequest(async (_: CoGuestStore, seats: LiveSeatStore) => {
      for (const id of ids) {
        if (!this.room.available) {
          return
        }
        if (this.currentGuests().some((user: SeatUserInfo) => user.userID === id)) {
          await seats.kickUserOutOfSeat(id)
        }
      }
    })
  }

  private selectLayout(choice: LayoutChoice): void {
    if (this.currentGuests().length > choice.capacity) {
      this.error = tr($r('app.string.co_guest_host_layout_capacity'), choice.capacity)
      return
    }
    this.runSeatRequest((guest: CoGuestStore) => this.setLayoutTemplate(guest, choice.template))
  }

  private async setLayoutTemplate(guest: CoGuestStore, template: CoGuestLayoutTemplate): Promise<void> {
    await guest.setLayoutTemplate(template)
    if (this.room.active) {
      this.confirmedTemplateID = template.templateId
    }
  }

  private async runSeatRequest(request: (guest: CoGuestStore, seats: LiveSeatStore) => Promise<void>): Promise<void> {
    if (this.busy || !this.room.available || !this.guest || !this.seats) {
      return
    }
    this.busy = true
    this.error = ''
    try {
      await request(this.guest, this.seats)
    } catch (err) {
      if (this.room.active) {
        this.error = failure(err as Error)
      }
    } finally {
      if (this.room.active) {
        this.busy = false
      }
    }
  }

  @Builder
  private requestSheet() {
    MemberSheet({ title: $r('app.string.co_guest_host_title'), rows: this.requests, error: this.error,
      empty: $r('app.string.co_guest_host_empty'), allowAction: !this.isFull(),
      available: this.room.available && !this.busy,
      change: (id: string) => this.replyToApplication(id, true), removeLabel: $r('app.string.co_guest_host_decline'),
      remove: (id: string) => this.replyToApplication(id, false) })
  }

  @Builder
  private memberSheet() {
    MemberSheet({ title: $r('app.string.guest_members'), rows: this.members, error: this.error,
      empty: $r('app.string.co_guest_management_empty'), available: this.room.available && !this.busy,
      change: (id: string, allowed: boolean) => this.setGuestMuted(id, allowed),
      removeLabel: $r('app.string.co_guest_management_remove'), remove: (id: string) => this.confirmRemoval(id),
      footer: () => { this.sheetFooter() } })
  }

  @Builder
  private sheetFooter() {
    Action({ label: $r('app.string.co_guest_management_disconnect_all'), danger: true,
      available: this.room.available && !this.busy && this.members.length > 0,
      action: () => this.confirmRemoval() }).id('guestManagement.disconnectAll')
  }

  build() {
    Column({ space: 8 }) {
      ErrorText({ message: this.error })
      if (this.confirmedTemplateID !== undefined) {
        ChoiceMenu({ title: $r('app.string.co_guest_management_layout'), available: this.room.available && !this.busy,
          options: layouts.map((choice: LayoutChoice) => choice.label),
          selected: layouts.findIndex((choice: LayoutChoice) => this.currentLayout() === choice),
          select: (index: number) => this.selectLayout(layouts[index]) }).id('guestManagement.layout')
        Action({ label: tr($r('app.string.co_guest_host_request_count'), this.requests.length), stretch: true,
          available: this.room.available, action: () => this.showRequests = true })
          .width('100%').id('guestManagement.requests')
          .bindSheet($$this.showRequests, this.requestSheet, { height: '70%', mode: SheetMode.EMBEDDED })
        Action({ label: tr($r('app.string.co_guest_management_count'), this.members.length), stretch: true,
          available: this.room.available, action: () => this.showMembers = true })
          .width('100%').id('guestManagement.members')
          .bindSheet($$this.showMembers, this.memberSheet, { height: '70%', mode: SheetMode.EMBEDDED })
      } else if (this.busy) {
        LoadingProgress().width(36).height(36)
      } else {
        Action({ label: $r('app.string.co_guest_host_retry_configuration'), available: this.room.available,
          action: () => this.configureSeats() }).id('guestManagement.retry')
      }
    }.width('100%')
  }
}

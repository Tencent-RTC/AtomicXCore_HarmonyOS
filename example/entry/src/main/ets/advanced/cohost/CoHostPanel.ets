import { CoHostLayoutTemplate, CoHostListener, CoHostState, CoHostStore, SeatUserInfo } from '@tencentcloud/atomicxcore'
import { ExampleDataObserver } from '../../common/ExampleDataObserver'
import { liveIDError } from '../../common/LiveID'
import { LiveRoom } from '../../common/LiveRoom'
import { failure, tr } from '../../common/Localization'
import { ErrorText } from '../../common/ui/ErrorText'
import { HostActions } from '../../common/ui/HostActions'
import { LiveIDField } from '../../common/ui/LiveIDField'

enum Phase { idle, inviting, incoming, joining, connected, leaving }

export class HostLink {
  readonly peer: SeatUserInfo
  readonly disconnect: () => void
  onStop?: () => void

  constructor(peer: SeatUserInfo, disconnect: () => void) {
    this.peer = peer
    this.disconnect = disconnect
  }
}

@Component
export struct CoHostPanel {
  @ObjectLink room: LiveRoom
  @BuilderParam connectedControls?: (room: LiveRoom, link: HostLink) => void
  @State @Watch('syncConnection') private state?: CoHostState = undefined
  @State private phase: Phase = Phase.idle
  @State private target: string = ''
  @State private busy: boolean = false
  @State private error: string = ''
  @State private notice: string = ''
  private store?: CoHostStore
  private listener: CoHostListener = new CoHostListener()
  private stopObserving?: () => void
  private link?: HostLink

  aboutToAppear(): void {
    this.store = CoHostStore.create(this.room.liveID)
    this.state = this.store.coHostState
    this.observeInvitations()
    this.stopObserving = ExampleDataObserver.observe(this.state.connected, () => this.syncConnection())
    this.room.onStop = () => this.stopConnection()
    this.syncConnection()
  }

  private syncConnection(): void {
    if (!this.room.active || !this.state) {
      return
    }
    const host = this.state.connected.getAllData().find((seat: SeatUserInfo) =>
      !!seat.userID && !!seat.liveID && seat.liveID !== this.room.liveID &&
        (this.phase === Phase.idle || seat.liveID === this.target))
    const applicant = this.state.applicant?.liveID
    if (host && !this.link) {
      this.target = host.liveID
      this.link = new HostLink(host, () => this.exitHostConnection())
      this.setPhase(Phase.connected)
    } else if (!host && this.link) {
      this.link.onStop?.()
      this.link = undefined
      this.setPhase(Phase.idle)
    } else if (applicant && this.phase === Phase.idle && !this.busy) {
      this.target = applicant
      this.setPhase(Phase.incoming)
    }
  }

  private observeInvitations(): void {
    this.listener.onCoHostRequestAccepted = to => {
      if (this.matches(Phase.inviting, to)) this.setPhase(Phase.joining)
    }
    this.listener.onCoHostRequestRejected = to => {
      if (this.matches(Phase.inviting, to)) this.setPhase(Phase.idle, $r('app.string.host_declined'))
    }
    this.listener.onCoHostRequestCancelled = from => {
      if (this.matches(Phase.incoming, from)) this.setPhase(Phase.idle, $r('app.string.host_cancelled'))
    }
    this.listener.onCoHostRequestTimeout = (from, to) => {
      if (this.matches(Phase.inviting, to) || this.matches(Phase.incoming, from)) {
        this.setPhase(Phase.idle, $r('app.string.host_timeout'))
      }
    }
    this.store?.addCoHostListener(this.listener)
  }

  private matches(phase: Phase, host: SeatUserInfo): boolean {
    return this.matchesPhase(phase) && this.target === host.liveID
  }

  private setPhase(next: Phase, notice?: Resource): void {
    this.phase = next
    this.notice = notice ? tr(notice) : ''
    this.error = ''
  }

  private async requestHostConnection(store: CoHostStore): Promise<void> {
    this.target = this.target.trim()
    this.error = this.target === this.room.liveID ? tr($r('app.string.co_host_self')) : liveIDError(this.target)
    if (this.error) return
    this.getUIContext().getFocusController().clearFocus()
    this.phase = Phase.inviting
    // Only a matching remote seat confirms the connection.
    await store.requestHostConnection(this.target, CoHostLayoutTemplate.HOST_VIDEO_LANDSCAPE_FIXED_2_SEATS, 15, '')
  }

  private async handleConnectionAction(accept: boolean): Promise<void> {
    const store = this.store
    if (!store || this.busy || !this.room.available) return
    this.error = this.notice = ''
    const phase = this.phase
    this.busy = true
    try {
      if (phase === Phase.idle && !this.state?.applicant) {
        await this.requestHostConnection(store)
      } else if (phase === Phase.inviting) {
        await store.cancelHostConnection(this.target)
        if (this.matchesPhase(phase)) this.setPhase(Phase.idle)
      } else if (phase === Phase.incoming && this.state?.applicant?.liveID === this.target) {
        if (accept) {
          await store.acceptHostConnection(this.target)
        } else {
          await store.rejectHostConnection(this.target)
        }
        if (this.matchesPhase(phase)) this.setPhase(accept ? Phase.joining : Phase.idle)
      }
    } catch (err) {
      if (this.matchesPhase(phase === Phase.idle ? Phase.inviting : phase)) {
        if (phase === Phase.idle) this.phase = Phase.idle
        this.error = failure(err as Error)
      }
    } finally {
      if (this.room.active) this.busy = false
    }
  }

  private matchesPhase(phase: Phase): boolean {
    return this.room.active && this.phase === phase
  }

  private async exitHostConnection(): Promise<void> {
    if (!this.store || !this.room.available || this.phase !== Phase.connected) return
    this.setPhase(Phase.leaving)
    try {
      await this.store.exitHostConnection()
    } catch (err) {
      if (this.matchesPhase(Phase.leaving)) {
        this.phase = Phase.connected
        this.error = failure(err as Error)
      }
    }
  }

  private stopConnection(): void {
    this.stopObserving?.()
    this.store?.removeCoHostListener(this.listener)
    this.link?.onStop?.()
    if (this.phase === Phase.connected) {
      this.store?.exitHostConnection().catch(() => {})
    } else if (this.phase === Phase.inviting) {
      this.store?.cancelHostConnection(this.target).catch(() => {})
    } else if (this.phase === Phase.incoming && !this.busy) {
      this.store?.rejectHostConnection(this.target).catch(() => {})
    }
  }

  build() {
    Column({ space: 8 }) {
      if (this.busy || this.phase === Phase.joining || this.phase === Phase.leaving) {
        Text($r('app.string.room_feature_working'))
      } else if (this.phase === Phase.idle) {
        LiveIDField({ value: $target, error: $error, fieldID: 'coHost.target',
          placeholder: $r('app.string.co_host_target'), submit: () => this.handleConnectionAction(true) })
        HostActions({ label: $r('app.string.co_host_invite'), available: this.room.available,
          action: () => this.handleConnectionAction(true) })
      } else if (this.phase === Phase.inviting) {
        HostActions({ label: $r('app.string.co_host_cancel'), available: this.room.available,
          status: tr($r('app.string.host_waiting'), this.target), action: () => this.handleConnectionAction(false) })
      } else if (this.phase === Phase.incoming) {
        HostActions({ label: $r('app.string.co_host_accept'), alternative: $r('app.string.co_host_reject'),
          status: tr($r('app.string.co_host_invited'), this.target), available: this.room.available,
          action: (accept: boolean) => this.handleConnectionAction(accept) })
      } else if (this.link && this.connectedControls) {
        this.connectedControls(this.room, this.link)
      } else {
        HostActions({ label: $r('app.string.co_host_disconnect'), available: this.room.available,
          status: tr($r('app.string.co_host_connected'), this.target), action: () => this.exitHostConnection() })
      }
      if (this.notice) {
        Text(this.notice)
      }
      ErrorText({ message: this.error })
    }
  }
}

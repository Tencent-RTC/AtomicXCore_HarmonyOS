import { BattleConfig, BattleListener, BattleState, BattleStore } from '@tencentcloud/atomicxcore'
import { ExampleDataObserver } from '../../common/ExampleDataObserver'
import { LiveRoom } from '../../common/LiveRoom'
import { failure, tr } from '../../common/Localization'
import { BattleCountdown } from '../../common/ui/BattleCountdown'
import { ErrorText } from '../../common/ui/ErrorText'
import { HostActions } from '../../common/ui/HostActions'
import { HostLink } from '../cohost/CoHostPanel'

enum Phase { idle, sending, sent, incoming, starting, active, ending }

@Component
export struct BattlePanel {
  @ObjectLink room: LiveRoom
  @Require link: HostLink
  @State @Watch('syncBattle') private state?: BattleState = undefined
  @State private phase: Phase = Phase.idle
  @State private busy: boolean = false
  @State private error: string = ''
  @State private notice: string = ''
  private battleID: string = ''
  private store?: BattleStore
  private listener: BattleListener = new BattleListener()
  private stopObserving?: () => void

  aboutToAppear(): void {
    this.store = BattleStore.create(this.room.liveID)
    this.state = this.store.battleState
    this.observeInvitations()
    this.stopObserving = ExampleDataObserver.observe(this.state.battleUsers, () => this.syncBattle())
    this.link.onStop = () => this.stopBattle()
    this.syncBattle()
  }

  private syncBattle(): void {
    if (!this.store || !this.state) return
    const info = this.state.currentBattleInfo
    if (!info) {
      if (this.phase === Phase.active || this.phase === Phase.ending) this.resetBattle()
      return
    }
    if (!info.battleID || this.phase === Phase.ending || (this.battleID && this.battleID !== info.battleID)) return
    const members = this.state.battleUsers.getAllData()
    if (members.some(user => user.userID === this.room.userID) &&
      members.some(user => user.userID === this.link.peer.userID)) {
      this.battleID = info.battleID
      this.phase = Phase.active
      this.notice = this.error = ''
    }
  }

  private async requestBattle(store: BattleStore): Promise<void> {
    const config = new BattleConfig()
    config.duration = 60
    config.needResponse = true
    const peer = this.link.peer.userID
    this.phase = Phase.sending
    const result = await store.requestBattle(config, [peer], 15)
    if (!this.store || this.phase !== Phase.sending) return
    const code = result.resultMap.get(peer)
    if (code !== undefined && code !== 0) {
      this.resetBattle()
      this.error = tr($r('app.string.battle_failed'), code)
    } else if (code === undefined || !result.battleInfo?.battleID) {
      this.resetBattle()
      this.error = tr($r('app.string.battle_no_result'))
    } else {
      this.battleID = result.battleInfo.battleID
      this.phase = Phase.sent
    }
  }

  private async handleBattleAction(accept: boolean): Promise<void> {
    const store = this.store
    if (!store || this.busy || !this.room.available) return
    const phase = this.phase
    const id = this.battleID
    this.error = this.notice = ''
    this.busy = true
    try {
      if (phase === Phase.idle) {
        if (!accept) this.link.disconnect()
        else if (!this.state?.currentBattleInfo) await this.requestBattle(store)
      } else if (phase === Phase.sent) {
        await store.cancelBattleRequest(id, [this.link.peer.userID])
        if (this.matches(phase, id)) this.resetBattle()
      } else if (phase === Phase.incoming) {
        if (accept) {
          await store.acceptBattle(id)
          if (this.matches(phase, id)) this.phase = Phase.starting
        } else {
          await store.rejectBattle(id)
          if (this.matches(phase, id)) this.resetBattle()
        }
      } else if (phase === Phase.active && this.state?.currentBattleInfo?.battleID === id) {
        await store.exitBattle(id)
        if (this.matches(phase, id)) this.phase = Phase.ending
      }
    } catch (err) {
      if (this.matches(phase === Phase.idle ? Phase.sending : phase, id)) {
        if (phase === Phase.idle) this.resetBattle()
        this.error = failure(err as Error)
      }
    } finally {
      if (this.store) this.busy = false
    }
  }

  private matches(phase: Phase, id: string): boolean {
    return !!this.store && this.phase === phase && this.battleID === id
  }

  private observeInvitations(): void {
    this.listener.onBattleRequestReceived = (id, from, to) => {
      const host = this.link.peer
      if (!this.store || this.phase !== Phase.idle || !id || from.userID !== host.userID ||
        to.userID !== this.room.userID || (from.liveID && from.liveID !== host.liveID) ||
        (to.liveID && to.liveID !== this.room.liveID)) return
      this.battleID = id
      this.phase = Phase.incoming
      this.error = this.notice = ''
    }
    this.listener.onBattleRequestAccept = id => {
      if (this.matches(Phase.sent, id)) this.phase = Phase.starting
    }
    this.listener.onBattleRequestReject = id => this.finishInvitation(id, $r('app.string.host_declined'))
    this.listener.onBattleRequestTimeout = id => this.finishInvitation(id, $r('app.string.host_timeout'))
    this.listener.onBattleRequestCancelled = id => this.finishInvitation(id, $r('app.string.host_cancelled'))
    this.store?.addBattleListener(this.listener)
  }

  private finishInvitation(id: string, reason: Resource): void {
    if (this.store && id && this.battleID === id && this.phase !== Phase.active && this.phase !== Phase.ending) {
      this.resetBattle()
      this.notice = tr(reason)
    }
  }

  private resetBattle(): void {
    this.battleID = ''
    this.phase = Phase.idle
    this.error = ''
  }

  private stopBattle(): void {
    const store = this.store
    if (!store) return
    this.store = undefined
    this.stopObserving?.()
    store.removeBattleListener(this.listener)
    if (this.busy) return
    if (this.phase === Phase.active) store.exitBattle(this.battleID).catch(() => {})
    if (this.phase === Phase.sent) store.cancelBattleRequest(this.battleID, [this.link.peer.userID]).catch(() => {})
    if (this.phase === Phase.incoming) store.rejectBattle(this.battleID).catch(() => {})
  }

  aboutToDisappear(): void {
    this.stopBattle()
  }

  private endSeconds(): number {
    const info = this.state?.currentBattleInfo
    return info ? info.endTime || info.startTime + info.config.duration : 0
  }

  build() {
    Column({ space: 8 }) {
      if (this.busy || this.phase === Phase.starting || this.phase === Phase.sending || this.phase === Phase.ending) {
        Text($r('app.string.room_feature_working'))
      } else if (this.phase === Phase.active) {
        BattleCountdown({ endSeconds: this.endSeconds() })
        HostActions({ label: $r('app.string.battle_end'), available: this.room.available,
          action: () => this.handleBattleAction(true) })
      } else if (this.phase === Phase.incoming) {
        HostActions({ label: $r('app.string.battle_accept'), alternative: $r('app.string.co_host_reject'),
          status: tr($r('app.string.battle_invited'), this.link.peer.liveID), available: this.room.available,
          action: (accept: boolean) => this.handleBattleAction(accept) })
      } else if (this.phase === Phase.sent) {
        HostActions({ label: $r('app.string.battle_cancel'), available: this.room.available,
          status: tr($r('app.string.host_waiting'), this.link.peer.liveID), action: () => this.handleBattleAction(false) })
      } else {
        HostActions({ label: $r('app.string.battle_start'), alternative: $r('app.string.co_host_disconnect'),
          status: tr($r('app.string.co_host_connected'), this.link.peer.liveID), available: this.room.available,
          action: (accept: boolean) => this.handleBattleAction(accept) })
      }
      if (this.notice) {
        Text(this.notice)
      }
      ErrorText({ message: this.error })
    }.width('100%')
  }
}

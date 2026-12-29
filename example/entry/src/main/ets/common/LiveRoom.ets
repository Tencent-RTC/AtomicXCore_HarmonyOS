// Created only after joinChannel succeeds or this room reaches CONNECTED.
@Observed
export class LiveRoom {
  readonly liveID: string
  readonly userID: string
  active: boolean = true
  connected: boolean = true
  foreground: boolean = true
  onStop?: () => void
  onPushStopped?: () => void

  constructor(liveID: string, userID: string, foreground: boolean = true) {
    this.liveID = liveID
    this.userID = userID
    this.foreground = foreground
  }

  get available(): boolean {
    return this.active && this.connected && this.foreground
  }

  stop(): void {
    if (this.active) {
      this.active = false
      this.onStop?.()
      this.onStop = undefined
      this.onPushStopped = undefined
    }
  }
}

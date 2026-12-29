import { AtomicPusher, DeviceState, DeviceStatus, DeviceStore, LiveSummaryState,
  LiveSummaryStore, PusherConnectState, PusherState } from '@tencentcloud/atomicxcore'
import { LiveRoom } from '../../common/LiveRoom'
import { ValueRow } from '../../common/ui/ValueRow'
import { metric } from '../../common/LiveMetrics'

@Component
export struct LiveStatisticsPanel {
  @ObjectLink room: LiveRoom
  @State private push?: PusherState = undefined
  @State private devices?: DeviceState = undefined
  @State private summary?: LiveSummaryState = undefined

  aboutToAppear(): void {
    this.push = AtomicPusher.shared().getState()
    this.devices = DeviceStore.shared().state as DeviceState
    this.summary = LiveSummaryStore.create(this.room.liveID).liveSummaryState
    this.room.onStop = () => this.stopObservingStatistics()
  }

  private stopObservingStatistics(): void {
    this.push = undefined
    this.devices = undefined
    this.summary = undefined
  }

  private currentPush(): PusherState | undefined {
    return this.push?.pusherInfo?.liveID === this.room.liveID ? this.push : undefined
  }

  private connectionLabel(): ResourceStr {
    const state = this.currentPush()?.networkState
    if (state === PusherConnectState.CONNECTED) {
      return $r('app.string.statistics_connected')
    }
    if (state === PusherConnectState.CONNECTING) {
      return $r('app.string.start_live_reconnecting')
    }
    return state === PusherConnectState.DISCONNECTED ? $r('app.string.statistics_disconnected') : '—'
  }

  private hasStatistics(): boolean {
    const push = this.currentPush()
    const stats = push?.statistics
    return push?.networkState === PusherConnectState.CONNECTED && !!stats &&
      (stats.videoWidth > 0 || stats.audioBitrate > 0 || stats.rtt > 0 || stats.packetLossRate > 0)
  }

  private hasVideoSample(): boolean {
    const stats = this.currentPush()?.statistics
    return this.hasStatistics() && this.devices?.cameraStatus === DeviceStatus.on &&
      !!stats && stats.videoWidth > 0 && stats.videoHeight > 0
  }

  private resolution(): string {
    const stats = this.currentPush()?.statistics
    return stats && this.hasVideoSample() ? stats.videoWidth.toString() + ' × ' + stats.videoHeight.toString() : '—'
  }

  build() {
    Column({ space: 6 }) {
      if (this.room.active && this.currentPush()) {
        Text(this.connectionLabel()).fontSize(16).fontWeight(FontWeight.Medium)
        ValueRow({ label: $r('app.string.statistics_video_size'), value: this.resolution() })
        ValueRow({ label: $r('app.string.statistics_fps'),
          value: metric(this.hasVideoSample() ? this.currentPush()?.statistics?.videoFps : undefined) })
        ValueRow({ label: $r('app.string.statistics_video_bitrate'),
          value: metric(this.hasVideoSample() ? this.currentPush()?.statistics?.videoBitrate : undefined) })
        ValueRow({ label: $r('app.string.statistics_audio_bitrate'),
          value: metric(this.hasStatistics() && this.devices?.microphoneStatus === DeviceStatus.on ?
            this.currentPush()?.statistics?.audioBitrate : undefined) })
        ValueRow({ label: $r('app.string.statistics_rtt'),
          value: metric(this.hasStatistics() ? this.currentPush()?.statistics?.rtt : undefined) })
        ValueRow({ label: $r('app.string.statistics_packet_loss'),
          value: metric(this.hasStatistics() ? this.currentPush()?.statistics?.packetLossRate : undefined) })
        Divider()
        ValueRow({ label: $r('app.string.audience_title'),
          value: metric(this.summary?.summaryData?.totalViewers) })
        ValueRow({ label: $r('app.string.summary_total_viewers'),
          value: metric(this.currentPush()?.totalViewerCount) })
        ValueRow({ label: $r('app.string.summary_likes_received'),
          value: metric(this.summary?.summaryData?.totalLikesReceived) })
        ValueRow({ label: $r('app.string.summary_gifts_received'),
          value: metric(this.summary?.summaryData?.totalGiftsSent) })
        ValueRow({ label: $r('app.string.summary_message_count'),
          value: metric(this.summary?.summaryData?.totalMessageSent) })
      }
    }.width('100%')
  }
}
